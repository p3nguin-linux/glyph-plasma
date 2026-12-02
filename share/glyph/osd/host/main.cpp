// O
#include <LayerShellQt/Shell>
#include <LayerShellQt/Window>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QScreen>
#include <QWindow>

int main(int argc, char **argv)
{
    if (argc < 2)
        return 2;
    LayerShellQt::Shell::useLayerShell();
    QGuiApplication app(argc, argv);

    QQmlApplicationEngine engine;
    const QScreen *scr = QGuiApplication::primaryScreen();
    engine.rootContext()->setContextProperty(QStringLiteral("hostScreenH"), scr ? scr->geometry().height() : 1080);
    engine.rootContext()->setContextProperty(QStringLiteral("layerHost"), true);
    engine.load(QUrl::fromLocalFile(QString::fromLocal8Bit(argv[1])));
    if (engine.rootObjects().isEmpty())
        return 1;

    auto *win = qobject_cast<QWindow *>(engine.rootObjects().first());
    if (!win)
        return 1;
    if (QGuiApplication::platformName().startsWith(QLatin1String("wayland"))) {
        if (auto *lw = LayerShellQt::Window::get(win)) {
            lw->setLayer(LayerShellQt::Window::LayerOverlay);
            lw->setAnchors(LayerShellQt::Window::Anchors(LayerShellQt::Window::AnchorBottom));
            lw->setMargins(QMargins(0, 0, 0, 24));
            lw->setExclusiveZone(-1);
            lw->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
            lw->setScope(QStringLiteral("glyph-osd"));
        }
    }
    win->setVisible(true);
    return app.exec();
}
