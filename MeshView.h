#pragma once

#include <QQuickPaintedItem>
#include <QVector>
#include <QVector3D>
#include <QVariantList>
#include <QVariantMap>

class QPainter;

class MeshView : public QQuickPaintedItem
{
    Q_OBJECT
    Q_PROPERTY(qreal rotationX READ rotationX WRITE setRotationX NOTIFY viewChanged)
    Q_PROPERTY(qreal rotationY READ rotationY WRITE setRotationY NOTIFY viewChanged)
    Q_PROPERTY(qreal zoomFactor READ zoomFactor WRITE setZoomFactor NOTIFY viewChanged)
    Q_PROPERTY(qreal panX READ panX WRITE setPanX NOTIFY viewChanged)
    Q_PROPERTY(qreal panY READ panY WRITE setPanY NOTIFY viewChanged)
    Q_PROPERTY(bool hasModel READ hasModel NOTIFY modelChanged)
    Q_PROPERTY(int selectedTriangle READ selectedTriangle NOTIFY selectionChanged)
    Q_PROPERTY(int selectedEdge READ selectedEdge NOTIFY selectionChanged)
    Q_PROPERTY(int edgeCount READ edgeCount NOTIFY modelChanged)
    Q_PROPERTY(int edgePointCount READ edgePointCount NOTIFY modelChanged)
    Q_PROPERTY(int paintedEdgeLabelCount READ paintedEdgeLabelCount NOTIFY diagnosticsChanged)
    Q_PROPERTY(int paintCount READ paintCount NOTIFY diagnosticsChanged)
    Q_PROPERTY(int lastPaintWidth READ lastPaintWidth NOTIFY diagnosticsChanged)
    Q_PROPERTY(int lastPaintHeight READ lastPaintHeight NOTIFY diagnosticsChanged)
    Q_PROPERTY(bool showEdgeNumbers READ showEdgeNumbers WRITE setShowEdgeNumbers NOTIFY selectionChanged)

public:
    explicit MeshView(QQuickItem *parent = nullptr);

    qreal rotationX() const { return m_rotationX; }
    qreal rotationY() const { return m_rotationY; }
    qreal zoomFactor() const { return m_zoomFactor; }
    qreal panX() const { return m_panX; }
    qreal panY() const { return m_panY; }
    bool hasModel() const { return !m_meshVertices.isEmpty(); }
    int selectedTriangle() const { return m_selectedTriangle; }
    int selectedEdge() const { return m_selectedEdge; }
    int edgeCount() const { return m_edges.size(); }
    int edgePointCount() const {
        int count = 0;
        for (const auto &edge : m_edges) count += edge.size();
        return count;
    }
    int paintedEdgeLabelCount() const { return m_paintedEdgeLabelCount; }
    int paintCount() const { return m_paintCount; }
    int lastPaintWidth() const { return m_lastPaintWidth; }
    int lastPaintHeight() const { return m_lastPaintHeight; }
    bool showEdgeNumbers() const { return m_showEdgeNumbers; }

    void setRotationX(qreal value);
    void setRotationY(qreal value);
    void setZoomFactor(qreal value);
    void setPanX(qreal value);
    void setPanY(qreal value);

    Q_INVOKABLE void resetView();
    Q_INVOKABLE void setViewTransform(qreal zoom, qreal panX, qreal panY);
    Q_INVOKABLE void setMesh(const QVariantList &flatVertices);
    Q_INVOKABLE void setEdges(const QVariantList &edgePolylines);
    Q_INVOKABLE void clearMesh();
    Q_INVOKABLE int pickTriangleAt(qreal x, qreal y);
    Q_INVOKABLE void setSelectedTriangle(int index);
    Q_INVOKABLE int pickEdgeAt(qreal x, qreal y);
    Q_INVOKABLE void setSelectedEdge(int index);
    Q_INVOKABLE void setHighlightedEdges(const QVariantList &indices);
    Q_INVOKABLE QVariantMap diagnosticSnapshot() const;
    void setShowEdgeNumbers(bool value);

    void paint(QPainter *painter) override;

signals:
    void viewChanged();
    void modelChanged();
    void selectionChanged();
    void diagnosticsChanged();

private:
    void rebuildGeometryCache();

    qreal m_rotationX = -24.0;
    qreal m_rotationY = 34.0;
    qreal m_zoomFactor = 1.0;
    qreal m_panX = 0.0;
    qreal m_panY = 0.0;
    QVector<QVector3D> m_meshVertices;
    QVector<QVector<QVector3D>> m_edges;
    QVector<QVector3D> m_normalizedMeshVertices;
    QVector<QVector<QVector3D>> m_normalizedEdges;
    QVector3D m_meshMidpoint;
    qreal m_meshFitScale = 1.0;
    int m_selectedTriangle = -1;
    int m_selectedEdge = -1;
    QVector<int> m_highlightedEdges;
    bool m_showEdgeNumbers = false;
    int m_paintedEdgeLabelCount = 0;
    int m_paintCount = 0;
    int m_lastPaintWidth = 0;
    int m_lastPaintHeight = 0;
};
