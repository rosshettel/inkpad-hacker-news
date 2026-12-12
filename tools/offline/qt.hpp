class QObject;
class QString {
public:
    const void *ref;
    const char16_t *s;
    __PTRDIFF_TYPE__ n;
    template<int N> QString(const char16_t (&lit)[N]) : ref(nullptr),s(lit),n(N-1) {}
};
#define QStringLiteral(txt) QString(u##txt)
class QCoreApplication {
public:
    static void setSetuidAllowed(bool);
    static int exec();
};
class QGuiApplication : public QCoreApplication {
    alignas(16) char opaque[1024];
public:
    QGuiApplication(int&,char**,int=0x060802);
    ~QGuiApplication();
    static int exec();
};
struct List {
    void *ref;
    void *data;
    __PTRDIFF_TYPE__ count;
    bool isEmpty() const {return count==0;}
    ~List() {}
};
class QQmlEngine {
    alignas(16) char opaque[1024];
public:
    void addImportPath(const QString &);
};
class QQmlApplicationEngine : public QQmlEngine {
public:
    QQmlApplicationEngine(QObject *parent=nullptr);
    void load(const QString &);
    List rootObjects() const;
    ~QQmlApplicationEngine();
};
class QSGRendererInterface { public: enum GraphicsApi {Software=1}; };
class QQuickWindow { public: static void setGraphicsApi(QSGRendererInterface::GraphicsApi); };
