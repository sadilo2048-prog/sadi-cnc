#include "MeshView.h"

#include <QPainter>
#include <QPolygonF>
#include <QLinearGradient>
#include <QVector>
#include <QtMath>
#include <utility>
#include <algorithm>
#include <array>
#include <cmath>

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
}

MeshView::MeshView(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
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

void MeshView::paint(QPainter *painter)
{
    const qreal w = width();
    const qreal h = height();
    if (w < 2.0 || h < 2.0)
        return;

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

    // Subtle ground grid for spatial orientation.
    QPen gridPen(QColor("#26313B"), 1.0);
    painter->setPen(gridPen);
    for (int i = -4; i <= 4; ++i) {
        const qreal v = i * 0.55;
        painter->drawLine(project({v, -1.12, -2.6}), project({v, -1.12, 2.6}));
        painter->drawLine(project({-2.6, -1.12, v}), project({2.6, -1.12, v}));
    }

    const std::array<Vec3, 8> vertices{{
        {-1.25, -0.82, -0.95}, {1.25, -0.82, -0.95},
        {1.25, 0.82, -0.95}, {-1.25, 0.82, -0.95},
        {-1.25, -0.82, 0.95}, {1.25, -0.82, 0.95},
        {1.25, 0.82, 0.95}, {-1.25, 0.82, 0.95}
    }};

    struct Face {
        std::array<int, 4> indices;
        qreal depth;
        QColor color;
    };

    const std::array<std::array<int, 4>, 6> faceIndices{{
        {{0, 1, 2, 3}}, {{4, 7, 6, 5}}, {{0, 4, 5, 1}},
        {{3, 2, 6, 7}}, {{0, 3, 7, 4}}, {{1, 5, 6, 2}}
    }};

    QVector<Face> faces;
    const Vec3 light = normalized({-0.45, 0.8, 0.65});
    for (const auto &indices : faceIndices) {
        const Vec3 a = transform(vertices[indices[0]]);
        const Vec3 b = transform(vertices[indices[1]]);
        const Vec3 c = transform(vertices[indices[2]]);
        const Vec3 normal = normalized(cross(subtract(b, a), subtract(c, a)));
        const qreal brightness = qBound<qreal>(0.22, 0.38 + std::abs(dot(normal, light)) * 0.62, 1.0);
        const qreal averageDepth = (a.z + b.z + c.z + transform(vertices[indices[3]]).z) * 0.25;
        QColor faceColor = QColor::fromRgbF(0.66 * brightness, 0.48 * brightness, 0.25 * brightness);
        faces.append({indices, averageDepth, faceColor});
    }

    std::sort(faces.begin(), faces.end(), [](const Face &a, const Face &b) {
        return a.depth < b.depth;
    });

    for (const Face &face : faces) {
        QPolygonF polygon;
        for (int index : face.indices)
            polygon << project(vertices[static_cast<size_t>(index)]);
        painter->setBrush(face.color);
        painter->setPen(QPen(QColor("#E3BD78"), 1.5));
        painter->drawPolygon(polygon);
    }

    // Coordinate axes.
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

    painter->restore();
}
