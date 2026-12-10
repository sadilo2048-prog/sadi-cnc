#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QString>

class ProjectStore final : public QObject
{
    Q_OBJECT

public:
    explicit ProjectStore(QObject *parent = nullptr);

    Q_INVOKABLE QVariantList listProjects() const;
    Q_INVOKABLE QVariantMap createProject(const QString &name);
    Q_INVOKABLE QVariantMap openProject(const QString &projectId) const;
    Q_INVOKABLE bool renameProject(const QString &projectId, const QString &name);
    Q_INVOKABLE bool touchProject(const QString &projectId);
    Q_INVOKABLE bool saveProjectModel(const QString &projectId, const QString &modelPath,
                                      const QString &modelName, const QString &dimensions);
    Q_INVOKABLE QString lastOpenedProjectId() const;
    Q_INVOKABLE bool setLastOpenedProject(const QString &projectId);

private:
    QVariantMap readProject(const QString &projectId) const;
};
