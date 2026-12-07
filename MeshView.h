#pragma once

#include <QQuickPaintedItem>

class QPainter;

class MeshView : public QQuickPaintedItem
{
    Q_OBJECT
    Q_PROPERTY(qreal rotationX READ rotationX WRITE setRotationX NOTIFY viewChanged)
    Q_PROPERTY(qreal rotationY READ rotationY WRITE setRotationY NOTIFY viewChanged)
    Q_PROPERTY(qreal zoomFactor READ zoomFactor WRITE setZoomFactor NOTIFY viewChanged)
    Q_PROPERTY(qreal panX READ panX WRITE setPanX NOTIFY viewChanged)
    Q_PROPERTY(qreal panY READ panY WRITE setPanY NOTIFY viewChanged)

public:
    explicit MeshView(QQuickItem *parent = nullptr);

    qreal rotationX() const { return m_rotationX; }
    qreal rotationY() const { return m_rotationY; }
    qreal zoomFactor() const { return m_zoomFactor; }
    qreal panX() const { return m_panX; }
    qreal panY() const { return m_panY; }

    void setRotationX(qreal value);
    void setRotationY(qreal value);
    void setZoomFactor(qreal value);
    void setPanX(qreal value);
    void setPanY(qreal value);

    Q_INVOKABLE void resetView();

    void paint(QPainter *painter) override;

signals:
    void viewChanged();

private:
    qreal m_rotationX = -24.0;
    qreal m_rotationY = 34.0;
    qreal m_zoomFactor = 1.0;
    qreal m_panX = 0.0;
    qreal m_panY = 0.0;
};
