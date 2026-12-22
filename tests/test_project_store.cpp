#include "ProjectStore.h"

#include <QCoreApplication>
#include <QSettings>
#include <QTemporaryDir>
#include <QTest>

class ProjectStoreTest final : public QObject
{
    Q_OBJECT

private:
    QTemporaryDir m_settingsDirectory;

private slots:
    void initTestCase()
    {
        QVERIFY(m_settingsDirectory.isValid());

        QCoreApplication::setOrganizationName(QStringLiteral("SadiTest"));
        QCoreApplication::setApplicationName(QStringLiteral("SadiCNCProjectStoreTests"));

        QSettings::setDefaultFormat(QSettings::IniFormat);
        QSettings::setPath(QSettings::IniFormat,
                           QSettings::UserScope,
                           m_settingsDirectory.path());
    }

    void init()
    {
        QSettings settings;
        settings.clear();
        settings.sync();
        QCOMPARE(settings.status(), QSettings::NoError);
    }

    void rejectsBlankProjectName()
    {
        ProjectStore store;

        QVERIFY(store.createProject(QStringLiteral("   ")).isEmpty());
        QVERIFY(store.listProjects().isEmpty());
    }

    void createsOpensAndRenamesProject()
    {
        ProjectStore store;

        const QVariantMap created = store.createProject(QStringLiteral("  Bracket  "));
        QVERIFY(!created.isEmpty());

        const QString projectId = created.value(QStringLiteral("id")).toString();
        QVERIFY(!projectId.isEmpty());
        QCOMPARE(created.value(QStringLiteral("name")).toString(),
                 QStringLiteral("Bracket"));
        QVERIFY(!created.value(QStringLiteral("createdAt")).toString().isEmpty());

        const QVariantMap opened = store.openProject(projectId);
        QCOMPARE(opened.value(QStringLiteral("id")).toString(), projectId);
        QCOMPARE(opened.value(QStringLiteral("name")).toString(),
                 QStringLiteral("Bracket"));

        QVERIFY(store.renameProject(projectId, QStringLiteral("Bracket v2")));
        QCOMPARE(store.openProject(projectId).value(QStringLiteral("name")).toString(),
                 QStringLiteral("Bracket v2"));
        QCOMPARE(store.listProjects().size(), 1);
    }

    void rejectsUnknownProjectOperations()
    {
        ProjectStore store;

        QVERIFY(store.openProject(QStringLiteral("missing")).isEmpty());
        QVERIFY(!store.renameProject(QStringLiteral("missing"),
                                     QStringLiteral("Renamed")));
        QVERIFY(!store.touchProject(QStringLiteral("missing")));
    }
};

QTEST_GUILESS_MAIN(ProjectStoreTest)

#include "test_project_store.moc"
