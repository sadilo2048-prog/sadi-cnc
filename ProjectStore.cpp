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


QVariantMap ProjectStore::camSetup(const QString &projectId) const
{
    if (readProject(projectId).isEmpty())
        return {};

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.beginGroup(QStringLiteral("cam"));
    QVariantMap setup = settings.value(QStringLiteral("machineSetup")).toMap();
    settings.endGroup();
    settings.endGroup();
    settings.endGroup();

    if (setup.isEmpty()) {
        setup.insert(QStringLiteral("machineName"), QStringLiteral("Tabriz FP4ME"));
        setup.insert(QStringLiteral("controllerName"), QStringLiteral("Siemens SINUMERIK"));
        setup.insert(QStringLiteral("controllerVariant"), QStringLiteral("808D / 808DT — نیازمند تأیید"));
        setup.insert(QStringLiteral("axisCount"), 3);
        setup.insert(QStringLiteral("units"), QStringLiteral("mm"));
        setup.insert(QStringLiteral("workOffset"), QStringLiteral("G54"));
        setup.insert(QStringLiteral("stockX"), 0.0);
        setup.insert(QStringLiteral("stockY"), 0.0);
        setup.insert(QStringLiteral("stockZ"), 0.0);
        setup.insert(QStringLiteral("fixtureNotes"), QString());
        setup.insert(QStringLiteral("configurationVerified"), false);
        setup.insert(QStringLiteral("verificationNote"),
                     QStringLiteral("نسخه دقیق کنترلر و تنظیمات ماشین هنوز تأیید نشده است."));
    }
    return setup;
}

bool ProjectStore::saveCamSetup(const QString &projectId, const QVariantMap &setup)
{
    if (readProject(projectId).isEmpty())
        return false;

    const QString machineName = setup.value(QStringLiteral("machineName")).toString().trimmed();
    const QString controllerName = setup.value(QStringLiteral("controllerName")).toString().trimmed();
    const QString controllerVariant = setup.value(QStringLiteral("controllerVariant")).toString().trimmed();
    const QString units = setup.value(QStringLiteral("units")).toString().trimmed();
    const QString workOffset = setup.value(QStringLiteral("workOffset")).toString().trimmed();
    const int axisCount = setup.value(QStringLiteral("axisCount")).toInt();

    if (machineName.isEmpty() || controllerName.isEmpty()
        || controllerVariant.isEmpty() || workOffset.isEmpty()
        || (axisCount != 3 && axisCount != 4 && axisCount != 5)
        || (units != QStringLiteral("mm") && units != QStringLiteral("inch"))) {
        return false;
    }

    auto readDimension = [&setup](const QString &key, double *value) -> bool {
        const QVariant raw = setup.value(key);
        if (raw.toString().trimmed().isEmpty()) {
            *value = 0.0;
            return true;
        }
        bool ok = false;
        const double parsed = raw.toDouble(&ok);
        if (!ok || parsed < 0.0)
            return false;
        *value = parsed;
        return true;
    };

    double stockX = 0.0;
    double stockY = 0.0;
    double stockZ = 0.0;
    if (!readDimension(QStringLiteral("stockX"), &stockX)
        || !readDimension(QStringLiteral("stockY"), &stockY)
        || !readDimension(QStringLiteral("stockZ"), &stockZ)) {
        return false;
    }
    const bool anyStockDimension = stockX > 0.0 || stockY > 0.0 || stockZ > 0.0;
    const bool completeStock = stockX > 0.0 && stockY > 0.0 && stockZ > 0.0;
    if (anyStockDimension && !completeStock)
        return false;

    QVariantMap stored = setup;
    stored.insert(QStringLiteral("machineName"), machineName);
    stored.insert(QStringLiteral("controllerName"), controllerName);
    stored.insert(QStringLiteral("controllerVariant"), controllerVariant);
    stored.insert(QStringLiteral("axisCount"), axisCount);
    stored.insert(QStringLiteral("units"), units);
    stored.insert(QStringLiteral("workOffset"), workOffset);
    stored.insert(QStringLiteral("stockX"), stockX);
    stored.insert(QStringLiteral("stockY"), stockY);
    stored.insert(QStringLiteral("stockZ"), stockZ);
    stored.insert(QStringLiteral("configurationVerified"), false);
    stored.insert(QStringLiteral("verificationNote"),
                  QStringLiteral("نیازمند تطبیق با پلاک ماشین، نسخه کنترلر و برنامه مرجع است."));

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.beginGroup(QStringLiteral("cam"));
    settings.setValue(QStringLiteral("machineSetup"), stored);
    settings.endGroup();
    settings.endGroup();
    settings.endGroup();
    settings.sync();
    return settings.status() == QSettings::NoError;
}

QVariantList ProjectStore::listTools(const QString &projectId) const
{
    if (readProject(projectId).isEmpty())
        return {};

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.beginGroup(QStringLiteral("cam"));
    const QVariantList tools = settings.value(QStringLiteral("tools")).toList();
    settings.endGroup();
    settings.endGroup();
    settings.endGroup();
    return tools;
}

QVariantMap ProjectStore::addTool(const QString &projectId, const QVariantMap &tool)
{
    QVariantMap result;
    if (readProject(projectId).isEmpty()) {
        result.insert(QStringLiteral("ok"), false);
        result.insert(QStringLiteral("error"), QStringLiteral("ابتدا یک پروژه معتبر باز کن."));
        return result;
    }

    const int toolNumber = tool.value(QStringLiteral("toolNumber")).toInt();
    const QString name = tool.value(QStringLiteral("name")).toString().trimmed();
    const QString type = tool.value(QStringLiteral("type")).toString().trimmed();
    const int flutes = tool.value(QStringLiteral("flutes")).toInt();

    bool diameterOk = false;
    bool fluteLengthOk = false;
    bool overallLengthOk = false;
    const double diameter = tool.value(QStringLiteral("diameterMm")).toDouble(&diameterOk);
    const double fluteLength = tool.value(QStringLiteral("fluteLengthMm")).toDouble(&fluteLengthOk);
    const double overallLength = tool.value(QStringLiteral("overallLengthMm")).toDouble(&overallLengthOk);

    if (toolNumber < 1 || toolNumber > 9999 || name.isEmpty() || type.isEmpty()
        || !diameterOk || diameter <= 0.0
        || !fluteLengthOk || fluteLength < 0.0
        || !overallLengthOk || overallLength < 0.0
        || flutes < 1 || flutes > 20) {
        result.insert(QStringLiteral("ok"), false);
        result.insert(QStringLiteral("error"),
                      QStringLiteral("شماره، نام، نوع، قطر و تعداد پره را معتبر وارد کن."));
        return result;
    }

    QVariantList tools = listTools(projectId);
    for (const QVariant &entry : tools) {
        const QVariantMap existing = entry.toMap();
        if (existing.value(QStringLiteral("toolNumber")).toInt() == toolNumber) {
            result.insert(QStringLiteral("ok"), false);
            result.insert(QStringLiteral("error"), QStringLiteral("این شماره ابزار قبلاً ثبت شده است."));
            return result;
        }
    }

    QVariantMap stored;
    stored.insert(QStringLiteral("id"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    stored.insert(QStringLiteral("toolNumber"), toolNumber);
    stored.insert(QStringLiteral("name"), name);
    stored.insert(QStringLiteral("type"), type);
    stored.insert(QStringLiteral("diameterMm"), diameter);
    stored.insert(QStringLiteral("fluteLengthMm"), fluteLength);
    stored.insert(QStringLiteral("overallLengthMm"), overallLength);
    stored.insert(QStringLiteral("flutes"), flutes);
    stored.insert(QStringLiteral("material"), tool.value(QStringLiteral("material")).toString().trimmed());
    stored.insert(QStringLiteral("holder"), tool.value(QStringLiteral("holder")).toString().trimmed());
    stored.insert(QStringLiteral("notes"), tool.value(QStringLiteral("notes")).toString().trimmed());
    stored.insert(QStringLiteral("createdAt"),
                  QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs));
    tools.append(stored);

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.beginGroup(QStringLiteral("cam"));
    settings.setValue(QStringLiteral("tools"), tools);
    settings.endGroup();
    settings.endGroup();
    settings.endGroup();
    settings.sync();

    const bool ok = settings.status() == QSettings::NoError;
    result.insert(QStringLiteral("ok"), ok);
    if (ok)
        result.insert(QStringLiteral("tool"), stored);
    else
        result.insert(QStringLiteral("error"), QStringLiteral("ذخیره ابزار در حافظه گوشی ناموفق بود."));
    return result;
}

bool ProjectStore::removeTool(const QString &projectId, const QString &toolId)
{
    if (toolId.trimmed().isEmpty() || readProject(projectId).isEmpty())
        return false;

    QVariantList tools = listTools(projectId);
    const int previousCount = tools.size();
    for (int i = tools.size() - 1; i >= 0; --i) {
        if (tools.at(i).toMap().value(QStringLiteral("id")).toString() == toolId)
            tools.removeAt(i);
    }
    if (tools.size() == previousCount)
        return false;

    QSettings settings;
    settings.beginGroup(QStringLiteral("projects"));
    settings.beginGroup(projectId);
    settings.beginGroup(QStringLiteral("cam"));
    settings.setValue(QStringLiteral("tools"), tools);
    settings.endGroup();
    settings.endGroup();
    settings.endGroup();
    settings.sync();
    return settings.status() == QSettings::NoError;
}
