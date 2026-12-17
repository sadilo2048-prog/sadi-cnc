#include <QGuiApplication>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QQmlApplicationEngine>
#include <QCoreApplication>
#include <QQmlContext>

#include "ProjectStore.h"
#include "MeshView.h"
#include "StepImporter.h"
#include "EdgeSelectionModel.h"

#include <qqml.h>

int main(int argc, char *argv[])
{
    // QQuickPaintedItem framebuffer rendering requires the OpenGL scene graph.
    // Keep this experiment isolated from the stable/reference branches.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QGuiApplication app(argc, argv);

    QCoreApplication::setApplicationName(QStringLiteral("Sadi CNC"));
    QCoreApplication::setOrganizationName(QStringLiteral("Sadi"));

    qmlRegisterType<MeshView>("SadiCNC", 1, 0, "MeshView");

    ProjectStore projectStore;
    StepImporter stepImporter;
    EdgeSelectionModel edgeSelectionModel;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("projectStore"), &projectStore);
    engine.rootContext()->setContextProperty(QStringLiteral("stepImporter"), &stepImporter);
    engine.rootContext()->setContextProperty(QStringLiteral("edgeSelectionModel"), &edgeSelectionModel);

    const QUrl mainUrl(QStringLiteral("qrc:/qt/qml/SadiCNC/Main.qml"));

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreated,
        &app,
        [mainUrl](QObject *obj, const QUrl &objUrl) {
            if (!obj && mainUrl == objUrl)
                QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection
    );

    engine.load(mainUrl);
    return app.exec();
}