#include "ProjectStore.h"

#include <QDateTime>
#include <QFileInfo>
#include <QSettings>
#include <QUuid>
#include <algorithm>

ProjectStore::ProjectStore(QObject *parent)
    : QObject(parent)
{
}

QVariantMap ProjectStore::readProject(const QString &projectId) const
{
    if (projectId.trimmed().isEmpty())
        return {};

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);

    if (!settings.contains(QStringLiteral("name"))) {
        settings.endGroup();
        settings.endGroup();
        return {};
    }

    QVariantMap project;
    project.insert(QStringLiteral("id"), projectId);
    project.insert(QStringLiteral("name"), settings.value(QStringLiteral("name")).toString());
    project.insert(QStringLiteral("createdAt"), settings.value(QStringLiteral("createdAt")).toString());
    project.insert(QStringLiteral("updatedAt"), settings.value(QStringLiteral("updatedAt")).toString());
    project.insert(QStringLiteral("modelPath"), settings.value(QStringLiteral("modelPath")).toString());
    project.insert(QStringLiteral("modelName"), settings.value(QStringLiteral("modelName")).toString());
    project.insert(QStringLiteral("modelDimensions"), settings.value(QStringLiteral("modelDimensions")).toString());

    settings.endGroup();
    settings.endGroup();
    return project;
}

QVariantList ProjectStore::listProjects() const
{
    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    const QStringList ids = settings.childGroups();
    settings.endGroup();

    QVariantList projects;
    for (const QString &id : ids) {
        const QVariantMap project = readProject(id);
        if (!project.isEmpty())
            projects.append(project);
    }

    std::sort(projects.begin(), projects.end(),
              [](const QVariant &left, const QVariant &right) {
        return left.toMap().value(QStringLiteral("updatedAt")).toString()
             > right.toMap().value(QStringLiteral("updatedAt")).toString();
    });

    return projects;
}

QVariantMap ProjectStore::createProject(const QString &name)
{
    const QString cleanName = name.trimmed();
    if (cleanName.isEmpty())
        return {};

    const QString id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    const QString now = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(id);
    settings.setValue(QStringLiteral("name"), cleanName);
    settings.setValue(QStringLiteral("createdAt"), now);
    settings.setValue(QStringLiteral("updatedAt"), now);
    settings.endGroup();
    settings.endGroup();
    settings.sync();

    if (settings.status() != QSettings::NoError)
        return {};

    return readProject(id);
}

QVariantMap ProjectStore::openProject(const QString &projectId) const
{
    return readProject(projectId);
}

bool ProjectStore::renameProject(const QString &projectId, const QString &name)
{
    const QString cleanName = name.trimmed();
    if (projectId.trimmed().isEmpty() || cleanName.isEmpty() || readProject(projectId).isEmpty())
        return false;

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.setValue(QStringLiteral("name"), cleanName);
    settings.setValue(QStringLiteral("updatedAt"),
                      QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs));
    settings.endGroup();
    settings.endGroup();
    settings.sync();
    return settings.status() == QSettings::NoError;
}

bool ProjectStore::touchProject(const QString &projectId)
{
    if (readProject(projectId).isEmpty())
        return false;

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.setValue(QStringLiteral("updatedAt"),
                      QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs));
    settings.endGroup();
    settings.endGroup();
    settings.sync();
    return settings.status() == QSettings::NoError;
}


QString ProjectStore::lastOpenedProjectId() const
{
    QSettings settings;
    const QString projectId = settings.value(QStringLiteral("lastOpenedProjectId")).toString();
    return readProject(projectId).isEmpty() ? QString() : projectId;
}

bool ProjectStore::setLastOpenedProject(const QString &projectId)
{
    if (readProject(projectId).isEmpty())
        return false;

    QSettings settings;
    settings.setValue(QStringLiteral("lastOpenedProjectId"), projectId);
    settings.sync();
    return settings.status() == QSettings::NoError;
}

bool ProjectStore::saveProjectModel(const QString &projectId, const QString &modelPath,
                                    const QString &modelName, const QString &dimensions)
{
    if (projectId.trimmed().isEmpty() || modelPath.trimmed().isEmpty()
        || modelName.trimmed().isEmpty() || !QFileInfo::exists(modelPath)
        || readProject(projectId).isEmpty()) {
        return false;
    }

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.setValue(QStringLiteral("modelPath"), modelPath);
    settings.setValue(QStringLiteral("modelName"), modelName);
    settings.setValue(QStringLiteral("modelDimensions"), dimensions);
    settings.setValue(QStringLiteral("updatedAt"),
                      QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs));
    settings.endGroup();
    settings.endGroup();
    settings.sync();
    return settings.status() == QSettings::NoError;
}
