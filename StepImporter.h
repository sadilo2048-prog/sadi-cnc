#pragma once

#include <QObject>
#include <QUrl>
#include <QVariantList>
#include <QVector>
#include <TopoDS_Face.hxx>
#include <TopoDS_Edge.hxx>

class StepImporter : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool loaded READ loaded NOTIFY modelChanged)
    Q_PROPERTY(int edgeCount READ edgeCount NOTIFY modelChanged)
    Q_PROPERTY(QString modelName READ modelName NOTIFY modelChanged)
    Q_PROPERTY(QString dimensions READ dimensions NOTIFY modelChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY modelChanged)
    Q_PROPERTY(QVariantList meshVertices READ meshVertices NOTIFY modelChanged)
    Q_PROPERTY(QVariantList meshFaceIndices READ meshFaceIndices NOTIFY modelChanged)
    Q_PROPERTY(QVariantList meshEdges READ meshEdges NOTIFY modelChanged)
    Q_PROPERTY(QString savedFilePath READ savedFilePath NOTIFY modelChanged)

public:
    explicit StepImporter(QObject *parent = nullptr);

    bool loaded() const { return m_loaded; }
    int edgeCount() const { return m_edges.size(); }
    QString modelName() const { return m_modelName; }
    QString dimensions() const { return m_dimensions; }
    QString errorMessage() const { return m_errorMessage; }
    QVariantList meshVertices() const { return m_meshVertices; }
    QVariantList meshFaceIndices() const { return m_meshFaceIndices; }
    QVariantList meshEdges() const { return m_meshEdges; }
    Q_INVOKABLE QVariantMap faceInfoForTriangle(int triangleIndex) const;
    Q_INVOKABLE QVariantMap edgeInfoForIndex(int edgeIndex) const;
    Q_INVOKABLE QVariantMap distanceBetweenEntities(const QString &firstType, int firstIndex,
                                                     const QString &secondType, int secondIndex) const;
    Q_INVOKABLE QVariantMap circleInfoForEntity(const QString &type, int index) const;
    Q_INVOKABLE void setImmersiveMode(bool enabled) const;
    QString savedFilePath() const { return m_savedFilePath; }

    Q_INVOKABLE bool importStep(const QUrl &sourceUrl);
    Q_INVOKABLE bool importStepForProject(const QUrl &sourceUrl, const QString &projectId);
    Q_INVOKABLE bool importStepPath(const QString &localPath);
    Q_INVOKABLE void clearModel();

signals:
    void modelChanged();

private:
    bool m_loaded = false;
    QString m_modelName;
    QString m_dimensions;
    QString m_errorMessage;
    QVariantList m_meshVertices;
    QVariantList m_meshFaceIndices;
    QVariantList m_meshEdges;
    QVector<TopoDS_Face> m_faces;
    QVector<TopoDS_Edge> m_edges;
    QString m_savedFilePath;
};