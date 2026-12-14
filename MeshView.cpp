#include "MeshView.h"

#include <QPainter>
#include <QPolygonF>
#include <QLinearGradient>
#include <QPainterPath>
#include <QVector>
#include <QtMath>

#include <algorithm>
#include <array>
#include <cmath>
#include <limits>

namespace {
struct Vec3 {
    qreal x;
    qreal y;
    qreal z;
};

Vec3 rotatePoint(const Vec3 &p, qreal rx, qreal ry)
{
    const qreal ax = qDegreesToRadians(rx);
    const qreal ay = qDegreesToRadians(ry);
    const qreal cy = std::cos(ax);
    const qreal sy = std::sin(ax);
    const qreal cx = std::cos(ay);
    const qreal sx = std::sin(ay);

    const qreal y1 = p.y * cy - p.z * sy;
    const qreal z1 = p.y * sy + p.z * cy;
    return {p.x * cx + z1 * sx, y1, -p.x * sx + z1 * cx};
}

Vec3 subtract(const Vec3 &a, const Vec3 &b)
{
    return {a.x - b.x, a.y - b.y, a.z - b.z};
}

Vec3 cross(const Vec3 &a, const Vec3 &b)
{
    return {a.y * b.z - a.z * b.y,
            a.z * b.x - a.x * b.z,
            a.x * b.y - a.y * b.x};
}

qreal dot(const Vec3 &a, const Vec3 &b)
{
    return a.x * b.x + a.y * b.y + a.z * b.z;
}

Vec3 normalized(const Vec3 &v)
{
    const qreal length = std::sqrt(dot(v, v));
    if (length < 0.0001)
        return {0.0, 0.0, 1.0};
    return {v.x / length, v.y / length, v.z / length};
}

struct MeshFace {
    std::array<Vec3, 3> points;
    qreal depth;
    QColor color;
    int triangleIndex;
};
}

MeshView::MeshView(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    // Render the painted 3D viewport into an OpenGL framebuffer when the
    // active Qt Quick backend supports it. This avoids uploading a full-size
    // CPU image texture on every camera update; non-OpenGL backends retain
    // Qt's normal image-rendering fallback.
    setRenderTarget(QQuickPaintedItem::FramebufferObject);
    setAntialiasing(true);
    setOpaquePainting(false);
}

void MeshView::setRotationX(qreal value)
{
    if (qFuzzyCompare(m_rotationX, value))
        return;
    m_rotationX = value;
    update();
    emit viewChanged();
}

void MeshView::setRotationY(qreal value)
{
    if (qFuzzyCompare(m_rotationY, value))
        return;
    m_rotationY = value;
    update();
    emit viewChanged();
}

void MeshView::setZoomFactor(qreal value)
{
    const qreal bounded = qBound<qreal>(0.45, value, 3.2);
    if (qFuzzyCompare(m_zoomFactor, bounded))
        return;
    m_zoomFactor = bounded;
    update();
    emit viewChanged();
}

void MeshView::setPanX(qreal value)
{
    if (qFuzzyCompare(m_panX, value))
        return;
    m_panX = value;
    update();
    emit viewChanged();
}

void MeshView::setPanY(qreal value)
{
    if (qFuzzyCompare(m_panY, value))
        return;
    m_panY = value;
    update();
    emit viewChanged();
}

void MeshView::setViewTransform(qreal zoom, qreal panX, qreal panY)
{
    const qreal boundedZoom = qBound<qreal>(0.45, zoom, 3.2);
    if (qFuzzyCompare(m_zoomFactor, boundedZoom)
        && qFuzzyCompare(m_panX, panX)
        && qFuzzyCompare(m_panY, panY)) {
        return;
    }

    // Apply the complete camera state as one transaction. Pinch gestures
    // update zoom and pan together; scheduling three independent property
    // updates can queue redundant paints and expose intermediate camera states.
    m_zoomFactor = boundedZoom;
    m_panX = panX;
    m_panY = panY;
    update();
    emit viewChanged();
}

void MeshView::resetView()
{
    m_rotationX = -24.0;
    m_rotationY = 34.0;
    m_zoomFactor = 1.0;
    m_panX = 0.0;
    m_panY = 0.0;
    update();
    emit viewChanged();
}

void MeshView::setMesh(const QVariantList &flatVertices)
{
    QVector<QVector3D> vertices;
    vertices.reserve(flatVertices.size() / 3);
    for (qsizetype i = 0; i + 2 < flatVertices.size(); i += 3) {
        vertices.append(QVector3D(flatVertices.at(i).toFloat(),
                                  flatVertices.at(i + 1).toFloat(),
                                  flatVertices.at(i + 2).toFloat()));
    }

    if (vertices.size() < 3 || vertices.size() % 3 != 0)
        return;

    m_meshVertices = std::move(vertices);
    rebuildGeometryCache();
    m_selectedTriangle = -1;
    m_selectedEdge = -1;
    resetView();
    emit modelChanged();
}


void MeshView::setEdges(const QVariantList &edgePolylines)
{
    m_edges.clear();
    m_edges.reserve(edgePolylines.size());
    for (const QVariant &edgeValue : edgePolylines) {
        const QVariantList coordinates = edgeValue.toList();
        QVector<QVector3D> points;
        points.reserve(coordinates.size() / 3);
        for (qsizetype i = 0; i + 2 < coordinates.size(); i += 3) {
            points.append(QVector3D(coordinates.at(i).toFloat(),
                                    coordinates.at(i + 1).toFloat(),
                                    coordinates.at(i + 2).toFloat()));
        }
        if (points.size() >= 2)
            m_edges.append(std::move(points));
    }
    m_selectedEdge = -1;
    m_highlightedEdges.clear();
    rebuildGeometryCache();
    update();
    emit modelChanged();
    emit selectionChanged();
}

void MeshView::rebuildGeometryCache()
{
    m_normalizedMeshVertices.clear();
    m_normalizedEdges.clear();
    if (m_meshVertices.isEmpty()) {
        m_meshMidpoint = {};
        m_meshFitScale = 1.0;
        return;
    }

    QVector3D minimum = m_meshVertices.first();
    QVector3D maximum = minimum;
    for (const QVector3D &point : m_meshVertices) {
        minimum.setX(std::min(minimum.x(), point.x()));
        minimum.setY(std::min(minimum.y(), point.y()));
        minimum.setZ(std::min(minimum.z(), point.z()));
        maximum.setX(std::max(maximum.x(), point.x()));
        maximum.setY(std::max(maximum.y(), point.y()));
        maximum.setZ(std::max(maximum.z(), point.z()));
    }

    m_meshMidpoint = (minimum + maximum) * 0.5f;
    const QVector3D extent = maximum - minimum;
    const qreal largestExtent = std::max<qreal>(
        0.001, std::max({qreal(extent.x()), qreal(extent.y()), qreal(extent.z())}));
    m_meshFitScale = 2.5 / largestExtent;

    m_normalizedMeshVertices.reserve(m_meshVertices.size());
    for (const QVector3D &point : m_meshVertices)
        m_normalizedMeshVertices.append((point - m_meshMidpoint) * float(m_meshFitScale));

    m_normalizedEdges.reserve(m_edges.size());
    for (const auto &edge : m_edges) {
        QVector<QVector3D> normalizedEdge;
        normalizedEdge.reserve(edge.size());
        for (const QVector3D &point : edge)
            normalizedEdge.append((point - m_meshMidpoint) * float(m_meshFitScale));
        m_normalizedEdges.append(std::move(normalizedEdge));
    }
}

void MeshView::clearMesh()
{
    if (m_meshVertices.isEmpty())
        return;
    m_meshVertices.clear();
    m_edges.clear();
    m_normalizedMeshVertices.clear();
    m_normalizedEdges.clear();
    m_selectedTriangle = -1;
    m_selectedEdge = -1;
    m_highlightedEdges.clear();
    update();
    emit modelChanged();
}

void MeshView::setSelectedTriangle(int index)
{
    const int count = m_meshVertices.size() / 3;
    const int value = (index >= 0 && index < count) ? index : -1;
    if (m_selectedTriangle == value) return;
    m_selectedTriangle = value;
    update();
    emit selectionChanged();
}

void MeshView::setShowEdgeNumbers(bool value)
{
    if (m_showEdgeNumbers == value)
        return;
    m_showEdgeNumbers = value;
    update();
    emit selectionChanged();
}

void MeshView::setSelectedEdge(int index)
{
    const int value = (index >= 0 && index < m_edges.size()) ? index : -1;
    if (m_selectedEdge == value)
        return;
    m_selectedEdge = value;
    update();
    emit selectionChanged();
}

void MeshView::setHighlightedEdges(const QVariantList &indices)
{
    QVector<int> values;
    values.reserve(indices.size());
    for (const QVariant &entry : indices) {
        bool ok = false;
        const int index = entry.toInt(&ok);
        if (ok && index >= 0 && index < m_edges.size() && !values.contains(index))
            values.append(index);
    }
    if (m_highlightedEdges == values)
        return;
    m_highlightedEdges = std::move(values);
    update();
    emit selectionChanged();
}

QVariantMap MeshView::diagnosticSnapshot() const
{
    return {
        {QStringLiteral("hasModel"), hasModel()},
        {QStringLiteral("meshVertexCount"), m_meshVertices.size()},
        {QStringLiteral("edgeCount"), m_edges.size()},
        {QStringLiteral("edgePointCount"), edgePointCount()},
        {QStringLiteral("showEdgeNumbers"), m_showEdgeNumbers},
        {QStringLiteral("selectedEdge"), m_selectedEdge},
        {QStringLiteral("paintedEdgeLabelCount"), m_paintedEdgeLabelCount},
        {QStringLiteral("paintCount"), m_paintCount},
        {QStringLiteral("paintWidth"), m_lastPaintWidth},
        {QStringLiteral("paintHeight"), m_lastPaintHeight}
    };
}

int MeshView::pickEdgeAt(qreal x, qreal y)
{
    if (m_meshVertices.isEmpty() || m_edges.isEmpty() || width() < 2 || height() < 2) {
        setSelectedEdge(-1);
        return -1;
    }

    // Rebuild the same model normalization and camera transform used by paint().

    const qreal screenScale = std::min(width(), height()) * 0.92 * m_zoomFactor;
    const QPointF screenCenter(width() * 0.5 + m_panX, height() * 0.49 + m_panY);

    auto toCamera = [&](const QVector3D &point) {
        return rotatePoint({point.x(), point.y(), point.z()}, m_rotationX, m_rotationY);
    };

    // Invert the perspective camera into a 3D ray through the touched pixel.
    const Vec3 rayOrigin{0.0, 0.0, 5.2};
    const Vec3 rayDirection = normalized({
        (x - screenCenter.x()) / screenScale,
        -(y - screenCenter.y()) / screenScale,
        -1.0
    });

    auto rayTriangleHit = [&](const Vec3 &a, const Vec3 &b, const Vec3 &c, qreal *hitT) {
        const Vec3 ab = subtract(b, a);
        const Vec3 ac = subtract(c, a);
        const Vec3 p = cross(rayDirection, ac);
        const qreal determinant = dot(ab, p);
        if (qAbs(determinant) < 1e-9)
            return false;

        const qreal inverseDeterminant = 1.0 / determinant;
        const Vec3 fromA = subtract(rayOrigin, a);
        const qreal u = dot(fromA, p) * inverseDeterminant;
        if (u < 0.0 || u > 1.0)
            return false;

        const Vec3 q = cross(fromA, ab);
        const qreal v = dot(rayDirection, q) * inverseDeterminant;
        if (v < 0.0 || u + v > 1.0)
            return false;

        const qreal t = dot(ac, q) * inverseDeterminant;
        if (t <= 0.0)
            return false;
        *hitT = t;
        return true;
    };

    // Find the first actual surface hit. This prevents a hidden back-side edge
    // from winning merely because its 2D projection is close to the finger.
    qreal firstSurfaceHit = std::numeric_limits<qreal>::max();
    for (qsizetype i = 0; i + 2 < m_normalizedMeshVertices.size(); i += 3) {
        const Vec3 a = toCamera(m_normalizedMeshVertices.at(i));
        const Vec3 b = toCamera(m_normalizedMeshVertices.at(i + 1));
        const Vec3 c = toCamera(m_normalizedMeshVertices.at(i + 2));
        qreal hitT = 0.0;
        if (rayTriangleHit(a, b, c, &hitT))
            firstSurfaceHit = std::min(firstSurfaceHit, hitT);
    }

    const qreal touchRadiusPixels = 36.0;
    qreal bestScore = std::numeric_limits<qreal>::max();
    int selected = -1;

    for (int edgeIndex = 0; edgeIndex < m_normalizedEdges.size(); ++edgeIndex) {
        const auto &points = m_normalizedEdges.at(edgeIndex);
        for (qsizetype i = 0; i + 1 < points.size(); ++i) {
            const Vec3 a = toCamera(points.at(i));
            const Vec3 b = toCamera(points.at(i + 1));
            const Vec3 segment = subtract(b, a);
            const Vec3 fromOrigin = subtract(rayOrigin, a);
            const qreal segmentLengthSquared = dot(segment, segment);
            if (segmentLengthSquared < 1e-12)
                continue;

            const qreal raySegmentDot = dot(rayDirection, segment);
            const qreal rayOriginDot = dot(rayDirection, fromOrigin);
            const qreal segmentOriginDot = dot(segment, fromOrigin);
            const qreal denominator = segmentLengthSquared - raySegmentDot * raySegmentDot;

            qreal segmentT = 0.0;
            if (qAbs(denominator) > 1e-12) {
                segmentT = (segmentOriginDot - raySegmentDot * rayOriginDot) / denominator;
            } else {
                segmentT = segmentOriginDot / segmentLengthSquared;
            }
            segmentT = qBound<qreal>(0.0, segmentT, 1.0);

            const Vec3 closestOnSegment{
                a.x + segment.x * segmentT,
                a.y + segment.y * segmentT,
                a.z + segment.z * segmentT
            };
            const qreal rayT = std::max<qreal>(
                0.0, dot(rayDirection, subtract(closestOnSegment, rayOrigin)));
            const Vec3 closestOnRay{
                rayOrigin.x + rayDirection.x * rayT,
                rayOrigin.y + rayDirection.y * rayT,
                rayOrigin.z + rayDirection.z * rayT
            };
            const Vec3 separation = subtract(closestOnSegment, closestOnRay);
            const qreal distanceSquared = dot(separation, separation);

            const qreal cameraDepth = std::max<qreal>(1.0, 5.2 - closestOnSegment.z);
            const qreal touchRadiusWorld = touchRadiusPixels * cameraDepth / screenScale;
            if (distanceSquared > touchRadiusWorld * touchRadiusWorld)
                continue;

            qreal depthPenalty = 0.0;
            if (firstSurfaceHit < std::numeric_limits<qreal>::max()) {
                const qreal depthDifference = qAbs(rayT - firstSurfaceHit);
                const qreal visibleDepthTolerance = std::max<qreal>(0.035, touchRadiusWorld * 1.5);
                if (depthDifference > visibleDepthTolerance)
                    continue;
                depthPenalty = depthDifference * depthDifference;
            }

            const qreal score = distanceSquared + depthPenalty;
            if (score < bestScore) {
                bestScore = score;
                selected = edgeIndex;
            }
        }
    }

    setSelectedEdge(selected);
    return selected;
}

int MeshView::pickTriangleAt(qreal x, qreal y)
{
    if (m_meshVertices.isEmpty() || width() < 2 || height() < 2) return -1;
    const qreal scale=std::min(width(),height())*0.92*m_zoomFactor;
    const QPointF center(width()*0.5+m_panX,height()*0.49+m_panY);
    auto project=[&](const QVector3D &p,qreal *depth) {
        const Vec3 r=rotatePoint({p.x(),p.y(),p.z()},m_rotationX,m_rotationY);
        *depth=std::max<qreal>(1.0,5.2-r.z);
        return QPointF(center.x()+r.x*scale/ *depth,center.y()-r.y*scale/ *depth);
    };
    auto edge=[](const QPointF&a,const QPointF&b,const QPointF&p){return (p.x()-a.x())*(b.y()-a.y())-(p.y()-a.y())*(b.x()-a.x());};
    const QPointF p(x,y); qreal nearest=std::numeric_limits<qreal>::max(); int found=-1;
    for(qsizetype i=0;i+2<m_normalizedMeshVertices.size();i+=3) {
        qreal da,db,dc; const auto a=project(m_normalizedMeshVertices[i],&da), b=project(m_normalizedMeshVertices[i+1],&db), d=project(m_normalizedMeshVertices[i+2],&dc);
        const qreal area=edge(a,b,d); if(qAbs(area)<0.0001) continue;
        const qreal wa=edge(b,d,p)/area, wb=edge(d,a,p)/area, wc=edge(a,b,p)/area;
        if(wa>=-0.002 && wb>=-0.002 && wc>=-0.002) {
            const qreal z=wa*da+wb*db+wc*dc;
            if(z<nearest){nearest=z;found=int(i/3);}
        }
    }
    setSelectedTriangle(found); return found;
}
void MeshView::paint(QPainter *painter)
{
    const qreal w = width();
    const qreal h = height();
    if (w < 2.0 || h < 2.0)
        return;

    ++m_paintCount;
    m_lastPaintWidth = qRound(w);
    m_lastPaintHeight = qRound(h);
    int drawnEdgeLabels = 0;
    QVector<QPair<QPointF, QString>> edgeLabels;

    painter->save();
    painter->setRenderHint(QPainter::Antialiasing, true);

    QLinearGradient background(0, 0, w, h);
    background.setColorAt(0.0, QColor("#171D24"));
    background.setColorAt(1.0, QColor("#0D1116"));
    painter->fillRect(QRectF(0, 0, w, h), background);

    const qreal cameraDistance = 5.2;
    const qreal scale = std::min(w, h) * 0.92 * m_zoomFactor;
    const QPointF center(w * 0.5 + m_panX, h * 0.49 + m_panY);

    auto transform = [this](const Vec3 &p) {
        return rotatePoint(p, m_rotationX, m_rotationY);
    };
    auto project = [&](const Vec3 &p) {
        const Vec3 t = transform(p);
        const qreal depth = std::max<qreal>(1.0, cameraDistance - t.z);
        return QPointF(center.x() + t.x * scale / depth,
                       center.y() - t.y * scale / depth);
    };

    QPen gridPen(QColor("#26313B"), 1.0);
    painter->setPen(gridPen);
    for (int i = -4; i <= 4; ++i) {
        const qreal v = i * 0.55;
        painter->drawLine(project({v, -1.12, -2.6}), project({v, -1.12, 2.6}));
        painter->drawLine(project({-2.6, -1.12, v}), project({2.6, -1.12, v}));
    }

    if (!m_meshVertices.isEmpty()) {

        const Vec3 light = normalized({-0.45, 0.8, 0.65});

        QVector<MeshFace> faces;
        faces.reserve(m_meshVertices.size() / 3);
        for (qsizetype i = 0; i + 2 < m_normalizedMeshVertices.size(); i += 3) {
            std::array<Vec3, 3> points;
            for (int j = 0; j < 3; ++j) {
                const QVector3D &p = m_normalizedMeshVertices.at(i + j);
                points[static_cast<size_t>(j)] = {p.x(), p.y(), p.z()};
            }

            const Vec3 a = transform(points[0]);
            const Vec3 b = transform(points[1]);
            const Vec3 c = transform(points[2]);
            const Vec3 normal = normalized(cross(subtract(b, a), subtract(c, a)));
            const qreal brightness = qBound<qreal>(
                0.20, 0.34 + std::abs(dot(normal, light)) * 0.66, 1.0);
            const qreal depth = (a.z + b.z + c.z) / 3.0;
            const QColor faceColor = QColor::fromRgbF(
                0.66 * brightness, 0.49 * brightness, 0.27 * brightness);
            faces.append({points, depth, faceColor, int(i / 3)});
        }

        std::sort(faces.begin(), faces.end(), [](const MeshFace &a, const MeshFace &b) {
            return a.depth < b.depth;
        });

        painter->setBrush(Qt::NoBrush);
        for (const MeshFace &face : faces) {
            QPolygonF polygon;
            for (const Vec3 &point : face.points)
                polygon << project(point);
            const bool selected = face.triangleIndex == m_selectedTriangle;
            painter->setBrush(selected ? QColor("#E8B94F") : face.color);
            painter->setPen(QPen(selected ? QColor("#FFF1C7") : QColor("#B9945D"), selected ? 2.0 : 0.55));
            painter->drawPolygon(polygon);
        }

        auto projectEdgePoint = [&](const QVector3D &point) {
            return project({point.x(), point.y(), point.z()});
        };
        for (int edgeIndex = 0; edgeIndex < m_normalizedEdges.size(); ++edgeIndex) {
            const auto &points = m_normalizedEdges.at(edgeIndex);
            if (points.size() < 2)
                continue;
            QPainterPath edgePath;
            edgePath.moveTo(projectEdgePoint(points.first()));
            for (qsizetype i = 1; i < points.size(); ++i)
                edgePath.lineTo(projectEdgePoint(points.at(i)));
            const bool selected = edgeIndex == m_selectedEdge || m_highlightedEdges.contains(edgeIndex);
            painter->setBrush(Qt::NoBrush);
            painter->setPen(QPen(selected ? QColor("#FFF0B8")
                                               : (m_showEdgeNumbers ? QColor("#F0C878") : QColor("#C9A66B")),
                                 selected ? 3.2 : (m_showEdgeNumbers ? 1.25 : 0.75),
                                 Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
            painter->drawPath(edgePath);

            if (m_showEdgeNumbers) {
                ++drawnEdgeLabels;
                const QVector3D labelPoint = points.at(points.size() / 2);
                edgeLabels.append(qMakePair(projectEdgePoint(labelPoint),
                                            QString::number(edgeIndex + 1)));
            }
        }
    } else {
        const std::array<Vec3, 8> vertices{{
            {-1.25, -0.82, -0.95}, {1.25, -0.82, -0.95},
            {1.25, 0.82, -0.95}, {-1.25, 0.82, -0.95},
            {-1.25, -0.82, 0.95}, {1.25, -0.82, 0.95},
            {1.25, 0.82, 0.95}, {-1.25, 0.82, 0.95}
        }};

        const std::array<std::array<int, 4>, 6> faceIndices{{
            {{0, 1, 2, 3}}, {{4, 7, 6, 5}}, {{0, 4, 5, 1}},
            {{3, 2, 6, 7}}, {{0, 3, 7, 4}}, {{1, 5, 6, 2}}
        }};

        struct CubeFace {
            std::array<int, 4> indices;
            qreal depth;
            QColor color;
        };

        QVector<CubeFace> faces;
        const Vec3 light = normalized({-0.45, 0.8, 0.65});
        for (const auto &indices : faceIndices) {
            const Vec3 a = transform(vertices[indices[0]]);
            const Vec3 b = transform(vertices[indices[1]]);
            const Vec3 c = transform(vertices[indices[2]]);
            const Vec3 normal = normalized(cross(subtract(b, a), subtract(c, a)));
            const qreal brightness = qBound<qreal>(
                0.22, 0.38 + std::abs(dot(normal, light)) * 0.62, 1.0);
            const qreal averageDepth =
                (a.z + b.z + c.z + transform(vertices[indices[3]]).z) * 0.25;
            const QColor faceColor = QColor::fromRgbF(
                0.66 * brightness, 0.48 * brightness, 0.25 * brightness);
            faces.append({indices, averageDepth, faceColor});
        }

        std::sort(faces.begin(), faces.end(), [](const CubeFace &a, const CubeFace &b) {
            return a.depth < b.depth;
        });

        for (const CubeFace &face : faces) {
            QPolygonF polygon;
            for (int index : face.indices)
                polygon << project(vertices[static_cast<size_t>(index)]);
            painter->setBrush(face.color);
            painter->setPen(QPen(QColor("#E3BD78"), 1.5));
            painter->drawPolygon(polygon);
        }
    }

    const Vec3 origin{0, 0, 0};
    const std::array<std::pair<Vec3, QColor>, 3> axes{{
        {{1.75, 0, 0}, QColor("#E46B63")},
        {{0, 1.75, 0}, QColor("#79C58A")},
        {{0, 0, 1.75}, QColor("#6EA9E8")}
    }};
    const std::array<QString, 3> labels{{"X", "Y", "Z"}};
    for (size_t i = 0; i < axes.size(); ++i) {
        painter->setPen(QPen(axes[i].second, 2.2, Qt::SolidLine, Qt::RoundCap));
        const QPointF end = project(axes[i].first);
        painter->drawLine(project(origin), end);
        painter->setPen(axes[i].second);
        painter->setFont(QFont("Sans Serif", 9, QFont::Bold));
        painter->drawText(end + QPointF(5, -4), labels[i]);
    }

    // Draw edge numbers last so axes and other overlays cannot cover them.
    if (m_showEdgeNumbers) {
        const QFont labelFont("Sans Serif", 10, QFont::Bold);
        painter->setFont(labelFont);
        for (const auto &entry : edgeLabels) {
            const QString &label = entry.second;
            const QSizeF labelSize(30.0, 25.0);
            const qreal left = qBound<qreal>(
                1.0, entry.first.x() - labelSize.width() * 0.5,
                std::max<qreal>(1.0, w - labelSize.width() - 1.0));
            const qreal top = qBound<qreal>(
                1.0, entry.first.y() - labelSize.height() * 0.5,
                std::max<qreal>(1.0, h - labelSize.height() - 1.0));
            const QRectF labelRect(left, top, labelSize.width(), labelSize.height());
            painter->setPen(QPen(QColor("#FFE2A6"), 1.6));
            painter->setBrush(QColor(8, 12, 17, 245));
            painter->drawRoundedRect(labelRect, 6.0, 6.0);
            painter->setPen(QColor("#FFF7E6"));
            painter->drawText(labelRect, Qt::AlignCenter, label);
        }
    }

    painter->restore();

    const bool diagnosticValuesChanged =
        m_paintedEdgeLabelCount != drawnEdgeLabels
        || m_lastPaintWidth != qRound(w)
        || m_lastPaintHeight != qRound(h);
    m_paintedEdgeLabelCount = drawnEdgeLabels;
    if (diagnosticValuesChanged || m_paintCount == 1)
        emit diagnosticsChanged();
}