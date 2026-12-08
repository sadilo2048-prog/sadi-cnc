#pragma once

#include <QObject>
#include <QUrl>
#include <QVariantList>
#include <QVector>
#include <TopoDS_Face.hxx>

class StepImporter : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool loaded READ loaded NOTIFY modelChanged)
    Q_PROPERTY(QString modelName READ modelName NOTIFY modelChanged)
    Q_PROPERTY(QString dimensions READ dimensions NOTIFY modelChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY modelChanged)
    Q_PROPERTY(QVariantList meshVertices READ meshVertices NOTIFY modelChanged)
    Q_PROPERTY(QVariantList meshFaceIndices READ meshFaceIndices NOTIFY modelChanged)
    Q_PROPERTY(QString savedFilePath READ savedFilePath NOTIFY modelChanged)

public:
    explicit StepImporter(QObject *parent = nullptr);

    bool loaded() const { return m_loaded; }
    QString modelName() const { return m_modelName; }
    QString dimensions() const { return m_dimensions; }
    QString errorMessage() const { return m_errorMessage; }
    QVariantList meshVertices() const { return m_meshVertices; }
    QVariantList meshFaceIndices() const { return m_meshFaceIndices; }
    Q_INVOKABLE QVariantMap faceInfoForTriangle(int triangleIndex) const;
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
    QVector<TopoDS_Face> m_faces;
    QString m_savedFilePath;
};