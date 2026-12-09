#include "StepImporter.h"

#include <BRepBndLib.hxx>
#include <BRepGProp.hxx>
#include <BRepExtrema_DistShapeShape.hxx>
#include <BRepAdaptor_Surface.hxx>
#include <BRepAdaptor_Curve.hxx>
#include <BRepAdaptor_Surface.hxx>
#include <GeomAbs_CurveType.hxx>
#include <gp_Circ.hxx>
#include <gp_Cylinder.hxx>
#include <GProp_GProps.hxx>
#include <GeomAbs_SurfaceType.hxx>
#include <BRepMesh_IncrementalMesh.hxx>
#include <BRep_Tool.hxx>
#include <Bnd_Box.hxx>
#include <IFSelect_ReturnStatus.hxx>
#include <Poly_Triangle.hxx>
#include <Poly_Triangulation.hxx>
#include <STEPControl_Reader.hxx>
#include <Standard_Failure.hxx>
#include <TopAbs_Orientation.hxx>
#include <TopAbs_ShapeEnum.hxx>
#include <TopExp_Explorer.hxx>
#include <TopLoc_Location.hxx>
#include <TopoDS.hxx>
#include <TopoDS_Face.hxx>
#include <TopoDS_Edge.hxx>
#include <TopoDS_Shape.hxx>
#include <gp_Pnt.hxx>
#include <gp_Trsf.hxx>

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QStandardPaths>
#include <QSaveFile>
#include <QTemporaryFile>
#include <QUuid>
#include <QUrl>

#include <algorithm>
#include <cmath>
#include <utility>

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QNativeInterface>
#endif

namespace {
bool copyResource(const QString &resourcePath, const QString &targetPath)
{
    if (QFile::exists(targetPath))
        return true;

    const QFileInfo targetInfo(targetPath);
    if (!QDir().mkpath(targetInfo.absolutePath()))
        return false;

    return QFile::copy(resourcePath, targetPath);
}

bool prepareOcctResources(QString *resourceRoot)
{
    const QString root = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
                         + QStringLiteral("/occt-resources");
    const QStringList files = {
        QStringLiteral("StdResource/Standard"),
        QStringLiteral("StdResource/StandardLite"),
        QStringLiteral("StdResource/Plugin"),
        QStringLiteral("StdResource/XCAF"),
        QStringLiteral("StdResource/TObj"),
        QStringLiteral("TObj/TObj.msg"),
        QStringLiteral("SHMessage/SHAPE.us"),
        QStringLiteral("SHMessage/SHAPE.fr"),
        QStringLiteral("StdResource/MigrationSheet.txt"),
        QStringLiteral("XSTEPResource/STEP"),
        QStringLiteral("XSTEPResource/IGES"),
        QStringLiteral("XSMessage/XSTEP.us"),
        QStringLiteral("XSMessage/XSTEP.fr"),
        QStringLiteral("UnitsAPI/Units.dat"),
        QStringLiteral("BOPAlgo/BOPAlgo.msg")
    };

    for (const QString &relative : files) {
        if (!copyResource(QStringLiteral(":/occt/") + relative,
                          root + QLatin1Char('/') + relative)) {
            return false;
        }
    }

    qputenv("CSF_OCCTResourcePath", root.toLocal8Bit());
    qputenv("CSF_STEPDefaults", (root + QStringLiteral("/XSTEPResource")).toLocal8Bit());
    qputenv("CSF_IGESDefaults", (root + QStringLiteral("/XSTEPResource")).toLocal8Bit());
    qputenv("CSF_XSMessage", (root + QStringLiteral("/XSMessage")).toLocal8Bit());
    qputenv("CSF_SHMessage", (root + QStringLiteral("/SHMessage")).toLocal8Bit());
    qputenv("CSF_StandardDefaults", (root + QStringLiteral("/StdResource")).toLocal8Bit());
    qputenv("CSF_StandardLiteDefaults", (root + QStringLiteral("/StdResource")).toLocal8Bit());
    qputenv("CSF_PluginDefaults", (root + QStringLiteral("/StdResource")).toLocal8Bit());
    qputenv("CSF_XCAFDefaults", (root + QStringLiteral("/StdResource")).toLocal8Bit());
    qputenv("CSF_TObjDefaults", (root + QStringLiteral("/StdResource")).toLocal8Bit());
    qputenv("CSF_TObjMessage", (root + QStringLiteral("/TObj")).toLocal8Bit());
    qputenv("CSF_MIGRATION_TYPES",
            (root + QStringLiteral("/StdResource/MigrationSheet.txt")).toLocal8Bit());
    qputenv("CSF_LANGUAGE", "us");
    qputenv("MMGT_CLEAR", "1");

    if (resourceRoot)
        *resourceRoot = root;
    return true;
}

bool copySelectedDocument(const QUrl &url, QTemporaryFile *temporaryFile, QString *error)
{
    QString sourcePath;
    if (url.isLocalFile())
        sourcePath = url.toLocalFile();
    else
        sourcePath = url.toString(QUrl::FullyEncoded);

    if (sourcePath.isEmpty()) {
        *error = QStringLiteral("مسیر فایل انتخاب‌شده معتبر نیست.");
        return false;
    }

    QFile source(sourcePath);
    if (!source.open(QIODevice::ReadOnly)) {
        *error = QStringLiteral("فایل انتخاب‌شده قابل خواندن نیست: %1").arg(source.errorString());
        return false;
    }

    if (!temporaryFile->open()) {
        *error = QStringLiteral("ساخت فایل موقت برای واردسازی ممکن نشد.");
        return false;
    }

    while (!source.atEnd()) {
        const QByteArray chunk = source.read(1024 * 1024);
        if (chunk.isEmpty() && source.error() != QFileDevice::NoError) {
            *error = QStringLiteral("هنگام خواندن فایل STEP خطا رخ داد.");
            return false;
        }
        if (temporaryFile->write(chunk) != chunk.size()) {
            *error = QStringLiteral("ذخیره موقت فایل STEP ناموفق بود.");
            return false;
        }
    }

    return temporaryFile->flush();
}

bool copyToPersistentFile(const QUrl &url, const QString &targetPath, QString *error)
{
    const QString sourcePath = url.isLocalFile()
                                   ? url.toLocalFile()
                                   : url.toString(QUrl::FullyEncoded);
    if (sourcePath.isEmpty()) {
        *error = QStringLiteral("مسیر فایل انتخاب‌شده معتبر نیست.");
        return false;
    }

    QFile source(sourcePath);
    if (!source.open(QIODevice::ReadOnly)) {
        *error = QStringLiteral("فایل انتخاب‌شده قابل خواندن نیست: %1").arg(source.errorString());
        return false;
    }

    if (!QDir().mkpath(QFileInfo(targetPath).absolutePath())) {
        *error = QStringLiteral("ساخت پوشه اختصاصی پروژه ناموفق بود.");
        return false;
    }

    QSaveFile target(targetPath);
    if (!target.open(QIODevice::WriteOnly)) {
        *error = QStringLiteral("ساخت فایل ذخیره‌شده پروژه ناموفق بود: %1").arg(target.errorString());
        return false;
    }

    while (!source.atEnd()) {
        const QByteArray chunk = source.read(1024 * 1024);
        if (chunk.isEmpty() && source.error() != QFileDevice::NoError) {
            *error = QStringLiteral("خواندن فایل STEP ناموفق بود.");
            return false;
        }
        if (target.write(chunk) != chunk.size()) {
            *error = QStringLiteral("نوشتن فایل STEP در پروژه ناموفق بود.");
            return false;
        }
    }

    if (!target.commit()) {
        *error = QStringLiteral("ثبت نهایی فایل STEP در پروژه ناموفق بود: %1").arg(target.errorString());
        return false;
    }
    return true;
}

}

StepImporter::StepImporter(QObject *parent)
    : QObject(parent)
{
}

bool StepImporter::importStep(const QUrl &sourceUrl)
{
    m_errorMessage.clear();

    if (sourceUrl.isEmpty()) {
        m_errorMessage = QStringLiteral("هیچ فایلی انتخاب نشده است.");
        emit modelChanged();
        return false;
    }

    QString resourceRoot;
    if (!prepareOcctResources(&resourceRoot)) {
        m_errorMessage = QStringLiteral("آماده‌سازی فایل‌های پیکربندی OCCT ناموفق بود.");
        emit modelChanged();
        return false;
    }

    QTemporaryFile temporaryFile(QDir::tempPath() + QStringLiteral("/sadi-cnc-step-XXXXXX"));
    QString copyError;
    if (!copySelectedDocument(sourceUrl, &temporaryFile, &copyError)) {
        m_errorMessage = copyError;
        emit modelChanged();
        return false;
    }

    STEPControl_Reader reader;
    const QByteArray localPath = QFile::encodeName(temporaryFile.fileName());
    if (reader.ReadFile(localPath.constData()) != IFSelect_RetDone) {
        m_errorMessage = QStringLiteral("OCCT نتوانست ساختار فایل STEP را بخواند. فرمت یا سلامت فایل را بررسی کن.");
        emit modelChanged();
        return false;
    }

    if (reader.TransferRoots() <= 0) {
        m_errorMessage = QStringLiteral("فایل باز شد، اما هیچ هندسه قابل انتقالی در آن پیدا نشد.");
        emit modelChanged();
        return false;
    }

    const TopoDS_Shape shape = reader.OneShape();
    if (shape.IsNull()) {
        m_errorMessage = QStringLiteral("هندسه سه‌بعدی معتبری در فایل پیدا نشد.");
        emit modelChanged();
        return false;
    }

    BRepMesh_IncrementalMesh mesher(shape, 0.1, Standard_False, 0.35, Standard_True);
    mesher.Perform();
    if (!mesher.IsDone()) {
        m_errorMessage = QStringLiteral("تبدیل هندسه STEP به مش سه‌بعدی ناموفق بود.");
        emit modelChanged();
        return false;
    }

    Bnd_Box bounds;
    BRepBndLib::Add(shape, bounds, Standard_True);
    if (bounds.IsVoid()) {
        m_errorMessage = QStringLiteral("ابعاد هندسه قابل محاسبه نیست.");
        emit modelChanged();
        return false;
    }

    Standard_Real xMin = 0.0, yMin = 0.0, zMin = 0.0;
    Standard_Real xMax = 0.0, yMax = 0.0, zMax = 0.0;
    bounds.Get(xMin, yMin, zMin, xMax, yMax, zMax);

    QVariantList vertices;
    int triangleCount = 0;
    QVector<TopoDS_Face> importedFaces;
    QVariantList triangleFaceIndices;
    int faceIndex = 0;
    for (TopExp_Explorer explorer(shape, TopAbs_FACE); explorer.More(); explorer.Next(), ++faceIndex) {
        const TopoDS_Face face = TopoDS::Face(explorer.Current());
        importedFaces.append(face);
        TopLoc_Location location;
        const Handle(Poly_Triangulation) triangulation = BRep_Tool::Triangulation(face, location);
        if (triangulation.IsNull())
            continue;

        triangleCount += triangulation->NbTriangles();
        if (triangleCount > 250000) {
            m_errorMessage = QStringLiteral("تعداد سطوح مش‌بندی‌شده بیش از حد مجاز این نسخه است.");
            emit modelChanged();
            return false;
        }

        for (Standard_Integer index = 1; index <= triangulation->NbTriangles(); ++index) {
            Standard_Integer a = 0, b = 0, c = 0;
            triangulation->Triangle(index).Get(a, b, c);
            if (face.Orientation() == TopAbs_REVERSED)
                std::swap(b, c);

            const gp_Trsf transform = location.Transformation();
            const gp_Pnt points[] = {
                triangulation->Node(a).Transformed(transform),
                triangulation->Node(b).Transformed(transform),
                triangulation->Node(c).Transformed(transform)
            };

            triangleFaceIndices.append(faceIndex);
            for (const gp_Pnt &point : points) {
                vertices.append(point.X());
                vertices.append(point.Y());
                vertices.append(point.Z());
            }
        }
    }

    QVector<TopoDS_Edge> importedEdges;
    QVariantList edgePolylines;
    for (TopExp_Explorer explorer(shape, TopAbs_EDGE); explorer.More(); explorer.Next()) {
        const TopoDS_Edge edge = TopoDS::Edge(explorer.Current());
        BRepAdaptor_Curve curve(edge);
        const Standard_Real first = curve.FirstParameter();
        const Standard_Real last = curve.LastParameter();
        if (!std::isfinite(first) || !std::isfinite(last) || last <= first)
            continue;

        const int segments = curve.GetType() == GeomAbs_Line ? 1 : 24;
        QVariantList points;
        for (int sample = 0; sample <= segments; ++sample) {
            const Standard_Real parameter = first + (last - first)
                                                  * Standard_Real(sample) / Standard_Real(segments);
            const gp_Pnt point = curve.Value(parameter);
            points.append(point.X());
            points.append(point.Y());
            points.append(point.Z());
        }
        if (points.size() >= 6) {
            importedEdges.append(edge);
            // Keep each edge polyline as one nested QVariant value.
            // QList::append(QList) would flatten all coordinates into the outer list,
            // while MeshView::setEdges expects one coordinate list per edge.
            edgePolylines.append(QVariant::fromValue(points));
        }
    }

    if (vertices.isEmpty()) {
        m_errorMessage = QStringLiteral("هندسه خوانده شد، اما مش قابل نمایش تولید نشد.");
        emit modelChanged();
        return false;
    }

    m_meshVertices = vertices;
    m_meshFaceIndices = triangleFaceIndices;
    m_meshEdges = edgePolylines;
    m_faces = importedFaces;
    m_edges = importedEdges;
    m_loaded = true;
    m_modelName = sourceUrl.fileName();
    if (m_modelName.isEmpty())
        m_modelName = QStringLiteral("STEP model");

    m_dimensions = QStringLiteral("%1 × %2 × %3 mm")
                       .arg(xMax - xMin, 0, 'f', 2)
                       .arg(yMax - yMin, 0, 'f', 2)
                       .arg(zMax - zMin, 0, 'f', 2);
    m_errorMessage.clear();
    emit modelChanged();
    return true;
}
bool StepImporter::importStepPath(const QString &localPath)
{
    if (localPath.trimmed().isEmpty()) {
        m_errorMessage = QStringLiteral("مسیر فایل ذخیره‌شده پروژه خالی است.");
        emit modelChanged();
        return false;
    }
    return importStep(QUrl::fromLocalFile(localPath));
}

bool StepImporter::importStepForProject(const QUrl &sourceUrl, const QString &projectId)
{
    m_errorMessage.clear();
    if (projectId.trimmed().isEmpty() || sourceUrl.isEmpty()) {
        m_errorMessage = QStringLiteral("ابتدا یک پروژه باز کن و سپس فایل STEP را انتخاب کن.");
        emit modelChanged();
        return false;
    }

    // Android document providers may return a temporary/content URL whose
    // display name has no extension. In that case, allow the file through and
    // let OCCT validate its actual STEP contents. Reject only a known,
    // conflicting extension.
    QString sourceName = sourceUrl.fileName();
    if (sourceName.isEmpty())
        sourceName = QFileInfo(sourceUrl.path()).fileName();

    QString extension = QFileInfo(sourceName).suffix().toLower();
    if (!extension.isEmpty()
        && extension != QStringLiteral("step")
        && extension != QStringLiteral("stp")) {
        m_errorMessage = QStringLiteral("فقط فایل‌های STEP و STP قابل ذخیره هستند.");
        emit modelChanged();
        return false;
    }
    if (extension.isEmpty())
        extension = QStringLiteral("step");

    const QString projectDirectory =
        QStandardPaths::writableLocation(QStandardPaths::AppDataLocation)
        + QStringLiteral("/projects/") + projectId;
    const QString savedName = QStringLiteral("model-")
                              + QUuid::createUuid().toString(QUuid::WithoutBraces)
                              + QLatin1Char('.') + extension;
    const QString targetPath = projectDirectory + QLatin1Char('/') + savedName;
    const QString originalName = sourceUrl.fileName().isEmpty()
                                     ? QStringLiteral("STEP model")
                                     : sourceUrl.fileName();

    if (!copyToPersistentFile(sourceUrl, targetPath, &m_errorMessage)) {
        emit modelChanged();
        return false;
    }

    if (!importStep(QUrl::fromLocalFile(targetPath))) {
        QFile::remove(targetPath);
        return false;
    }

    m_savedFilePath = targetPath;
    m_modelName = originalName;
    emit modelChanged();
    return true;
}

QVariantMap StepImporter::faceInfoForTriangle(int triangleIndex) const
{
    QVariantMap result;
    if (triangleIndex < 0 || triangleIndex >= m_meshFaceIndices.size()) return result;
    const int faceIndex = m_meshFaceIndices.at(triangleIndex).toInt();
    if (faceIndex < 0 || faceIndex >= m_faces.size()) return result;
    const TopoDS_Face &face = m_faces.at(faceIndex);
    GProp_GProps props;
    BRepGProp::SurfaceProperties(face, props);
    const gp_Pnt center = props.CentreOfMass();
    BRepAdaptor_Surface surface(face, Standard_True);
    QString type;
    switch (surface.GetType()) {
    case GeomAbs_Plane: type = QStringLiteral("صفحه"); break;
    case GeomAbs_Cylinder: type = QStringLiteral("استوانه"); break;
    case GeomAbs_Cone: type = QStringLiteral("مخروط"); break;
    case GeomAbs_Sphere: type = QStringLiteral("کره"); break;
    case GeomAbs_Torus: type = QStringLiteral("توروس"); break;
    case GeomAbs_BezierSurface: type = QStringLiteral("بزیر"); break;
    case GeomAbs_BSplineSurface: type = QStringLiteral("B-Spline"); break;
    case GeomAbs_SurfaceOfRevolution: type = QStringLiteral("دورانی"); break;
    case GeomAbs_SurfaceOfExtrusion: type = QStringLiteral("اکسترود"); break;
    default: type = QStringLiteral("سطح آزاد"); break;
    }
    result.insert(QStringLiteral("faceNumber"), faceIndex + 1);
    result.insert(QStringLiteral("surfaceType"), type);
    result.insert(QStringLiteral("area"), props.Mass());
    result.insert(QStringLiteral("centerX"), center.X());
    result.insert(QStringLiteral("centerY"), center.Y());
    result.insert(QStringLiteral("centerZ"), center.Z());
    return result;
}


QVariantMap StepImporter::edgeInfoForIndex(int edgeIndex) const
{
    QVariantMap result;
    if (edgeIndex < 0 || edgeIndex >= m_edges.size())
        return result;

    const TopoDS_Edge &edge = m_edges.at(edgeIndex);
    GProp_GProps props;
    BRepGProp::LinearProperties(edge, props);
    const gp_Pnt center = props.CentreOfMass();
    BRepAdaptor_Curve curve(edge);
    QString type;
    switch (curve.GetType()) {
    case GeomAbs_Line: type = QStringLiteral("خط مستقیم"); break;
    case GeomAbs_Circle: type = QStringLiteral("قوس دایره‌ای"); break;
    case GeomAbs_Ellipse: type = QStringLiteral("بیضی"); break;
    case GeomAbs_Hyperbola: type = QStringLiteral("هذلولی"); break;
    case GeomAbs_Parabola: type = QStringLiteral("سهمی"); break;
    case GeomAbs_BezierCurve: type = QStringLiteral("بزیر"); break;
    case GeomAbs_BSplineCurve: type = QStringLiteral("B-Spline"); break;
    case GeomAbs_OffsetCurve: type = QStringLiteral("منحنی آفست"); break;
    default: type = QStringLiteral("منحنی آزاد"); break;
    }

    const Standard_Real edgeLength = props.Mass();
    const QString lengthLabel = std::isfinite(edgeLength)
                                    ? QString::number(edgeLength, 'f', 3) + QStringLiteral(" mm")
                                    : QStringLiteral("نامعتبر");
    const QString edgeSummary = QStringLiteral("%1 | طول: %2").arg(type, lengthLabel);

    result.insert(QStringLiteral("edgeNumber"), edgeIndex + 1);
    result.insert(QStringLiteral("curveTypeLabel"), type);
    result.insert(QStringLiteral("edgeLengthMm"), edgeLength);
    result.insert(QStringLiteral("edgeSummary"), edgeSummary);
    result.insert(QStringLiteral("centerX"), center.X());
    result.insert(QStringLiteral("centerY"), center.Y());
    result.insert(QStringLiteral("centerZ"), center.Z());
    return result;
}

QVariantMap StepImporter::distanceBetweenEntities(const QString &firstType, int firstIndex,
                                                   const QString &secondType, int secondIndex) const
{
    QVariantMap result;
    TopoDS_Shape firstShape;
    TopoDS_Shape secondShape;

    const auto resolveShape = [this](const QString &type, int index, TopoDS_Shape *shape) -> bool {
        if (!shape || index < 0)
            return false;
        if (type == QStringLiteral("face") && index < m_faces.size()) {
            *shape = m_faces.at(index);
            return !shape->IsNull();
        }
        if (type == QStringLiteral("edge") && index < m_edges.size()) {
            *shape = m_edges.at(index);
            return !shape->IsNull();
        }
        return false;
    };

    if (!resolveShape(firstType, firstIndex, &firstShape)
        || !resolveShape(secondType, secondIndex, &secondShape)) {
        result.insert(QStringLiteral("valid"), false);
        result.insert(QStringLiteral("error"), QStringLiteral("هندسه انتخاب‌شده برای اندازه‌گیری معتبر نیست."));
        return result;
    }

    try {
        BRepExtrema_DistShapeShape measurement(firstShape, secondShape);
        measurement.Perform();
        if (!measurement.IsDone() || measurement.NbSolution() < 1) {
            result.insert(QStringLiteral("valid"), false);
            result.insert(QStringLiteral("error"), QStringLiteral("محاسبه فاصله بین دو هندسه ناموفق بود."));
            return result;
        }

        const Standard_Real distance = measurement.Value();
        if (!std::isfinite(distance)) {
            result.insert(QStringLiteral("valid"), false);
            result.insert(QStringLiteral("error"), QStringLiteral("نتیجه اندازه‌گیری معتبر نیست."));
            return result;
        }

        result.insert(QStringLiteral("valid"), true);
        result.insert(QStringLiteral("distanceMm"), distance);
        const gp_Pnt point1 = measurement.PointOnShape1(1);
        const gp_Pnt point2 = measurement.PointOnShape2(1);
        result.insert(QStringLiteral("point1X"), point1.X());
        result.insert(QStringLiteral("point1Y"), point1.Y());
        result.insert(QStringLiteral("point1Z"), point1.Z());
        result.insert(QStringLiteral("point2X"), point2.X());
        result.insert(QStringLiteral("point2Y"), point2.Y());
        result.insert(QStringLiteral("point2Z"), point2.Z());
    } catch (const Standard_Failure &) {
        result.insert(QStringLiteral("valid"), false);
        result.insert(QStringLiteral("error"), QStringLiteral("OCCT هنگام محاسبه فاصله خطا داد."));
    }

    return result;
}


QVariantMap StepImporter::circleInfoForEntity(const QString &type, int index) const
{
    QVariantMap result;
    TopoDS_Shape shape;
    if (index < 0) {
        result.insert(QStringLiteral("valid"), false);
        result.insert(QStringLiteral("error"), QStringLiteral("هندسه انتخاب‌شده معتبر نیست."));
        return result;
    }

    if (type == QStringLiteral("edge") && index < m_edges.size())
        shape = m_edges.at(index);
    else if (type == QStringLiteral("face") && index < m_faces.size())
        shape = m_faces.at(index);

    if (shape.IsNull()) {
        result.insert(QStringLiteral("valid"), false);
        result.insert(QStringLiteral("error"), QStringLiteral("لبه یا وجه انتخاب‌شده پیدا نشد."));
        return result;
    }

    try {
        Standard_Real radius = 0.0;
        gp_Pnt center;
        bool foundCircle = false;
        QString centerDescription = QStringLiteral("مرکز دایره");

        if (type == QStringLiteral("edge")) {
            BRepAdaptor_Curve curve(TopoDS::Edge(shape));
            if (curve.GetType() == GeomAbs_Circle) {
                const gp_Circ circle = curve.Circle();
                radius = circle.Radius();
                center = circle.Location();
                foundCircle = true;
            }
        } else if (type == QStringLiteral("face")) {
            const TopoDS_Face face = TopoDS::Face(shape);
            // Prefer a circular boundary edge; for a circular planar face this
            // gives the actual circle center rather than the face centroid.
            for (TopExp_Explorer explorer(face, TopAbs_EDGE); explorer.More(); explorer.Next()) {
                const TopoDS_Edge edge = TopoDS::Edge(explorer.Current());
                BRepAdaptor_Curve curve(edge);
                if (curve.GetType() == GeomAbs_Circle) {
                    const gp_Circ circle = curve.Circle();
                    if (!foundCircle || circle.Radius() > radius) {
                        radius = circle.Radius();
                        center = circle.Location();
                        foundCircle = true;
                    }
                }
            }

            // A cylindrical face may have trimmed/non-circular boundaries.
            // In that case report the cylinder axis origin as its center reference.
            if (!foundCircle) {
                BRepAdaptor_Surface surface(face, Standard_True);
                if (surface.GetType() == GeomAbs_Cylinder) {
                    const gp_Cylinder cylinder = surface.Cylinder();
                    radius = cylinder.Radius();
                    center = cylinder.Position().Location();
                    centerDescription = QStringLiteral("مبدأ محور استوانه");
                    foundCircle = true;
                }
            }
        }

        if (!foundCircle || !std::isfinite(radius) || radius <= 0.0) {
            result.insert(QStringLiteral("valid"), false);
            result.insert(QStringLiteral("error"),
                          QStringLiteral("هندسه انتخاب‌شده دایره یا سطح استوانه‌ای قابل اندازه‌گیری نیست. یک لبه دایره‌ای یا وجه استوانه‌ای را انتخاب کن."));
            return result;
        }

        result.insert(QStringLiteral("valid"), true);
        result.insert(QStringLiteral("radiusMm"), radius);
        result.insert(QStringLiteral("diameterMm"), radius * 2.0);
        result.insert(QStringLiteral("centerX"), center.X());
        result.insert(QStringLiteral("centerY"), center.Y());
        result.insert(QStringLiteral("centerZ"), center.Z());
        result.insert(QStringLiteral("centerDescription"), centerDescription);
        result.insert(QStringLiteral("entityType"), type);
    } catch (const Standard_Failure &) {
        result.insert(QStringLiteral("valid"), false);
        result.insert(QStringLiteral("error"), QStringLiteral("OCCT هنگام تشخیص دایره خطا داد."));
    }

    return result;
}


void StepImporter::setImmersiveMode(bool enabled) const
{
#ifdef Q_OS_ANDROID
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([enabled]() {
        QJniObject activity = QNativeInterface::QAndroidApplication::context();
        if (!activity.isValid())
            return QVariant();
        QJniObject androidWindow = activity.callObjectMethod(
            "getWindow", "()Landroid/view/Window;");
        if (!androidWindow.isValid())
            return QVariant();
        QJniObject decorView = androidWindow.callObjectMethod(
            "getDecorView", "()Landroid/view/View;");
        if (!decorView.isValid())
            return QVariant();

        // LAYOUT_STABLE | LAYOUT_HIDE_NAVIGATION | LAYOUT_FULLSCREEN |
        // HIDE_NAVIGATION | FULLSCREEN | IMMERSIVE_STICKY
        const jint immersiveFlags = 0x00000100 | 0x00000200 | 0x00000400
                                    | 0x00000002 | 0x00000004 | 0x00001000;
        decorView.callMethod<void>("setSystemUiVisibility", "(I)V",
                                   enabled ? immersiveFlags : 0);
        return QVariant();
    }).waitForFinished();
#else
    Q_UNUSED(enabled);
#endif
}

void StepImporter::clearModel()
{
    m_loaded = false;
    m_modelName.clear();
    m_dimensions.clear();
    m_errorMessage.clear();
    m_meshVertices.clear();
    m_meshFaceIndices.clear();
    m_meshEdges.clear();
    m_faces.clear();
    m_edges.clear();
    m_savedFilePath.clear();
    emit modelChanged();
}
