#include <QSignalSpy>
#include <QTest>

#include "EdgeSelectionModel.h"

class EdgeSelectionModelTest final : public QObject
{
    Q_OBJECT

private slots:
    void startsEmpty()
    {
        EdgeSelectionModel model;
        QCOMPARE(model.rowCount(), 0);
        QCOMPARE(model.count(), 0);
    }

    void resetCreatesStableRowsAndRoles()
    {
        EdgeSelectionModel model;
        model.resetForEdges(5, {1, 3, 99, -1});

        QCOMPARE(model.rowCount(), 5);
        QCOMPARE(model.count(), 5);
        QCOMPARE(model.data(model.index(0, 0), EdgeSelectionModel::EdgeIndexRole).toInt(), 0);
        QCOMPARE(model.data(model.index(3, 0), EdgeSelectionModel::EdgeIndexRole).toInt(), 3);
        QCOMPARE(model.data(model.index(0, 0), EdgeSelectionModel::SelectedRole).toBool(), false);
        QCOMPARE(model.data(model.index(1, 0), EdgeSelectionModel::SelectedRole).toBool(), true);
        QCOMPARE(model.data(model.index(3, 0), EdgeSelectionModel::SelectedRole).toBool(), true);
        QCOMPARE(model.data(model.index(4, 0), EdgeSelectionModel::SelectedRole).toBool(), false);
    }

    void selectionUpdatesOnlyTheChangedRole()
    {
        EdgeSelectionModel model;
        model.resetForEdges(180, {});
        QSignalSpy changedSpy(&model, &QAbstractItemModel::dataChanged);

        QVERIFY(model.setSelected(74, true));
        QCOMPARE(changedSpy.count(), 1);
        const QList<QVariant> arguments = changedSpy.takeFirst();
        const QModelIndex first = qvariant_cast<QModelIndex>(arguments.at(0));
        const QModelIndex last = qvariant_cast<QModelIndex>(arguments.at(1));
        QCOMPARE(first.row(), 74);
        QCOMPARE(last.row(), 74);
        QCOMPARE(arguments.at(2).value<QList<int>>(),
                 QList<int>{static_cast<int>(EdgeSelectionModel::SelectedRole)});
        QCOMPARE(model.data(model.index(74, 0), EdgeSelectionModel::SelectedRole).toBool(), true);

        QVERIFY(model.setSelected(74, true));
        QCOMPARE(changedSpy.count(), 0);
    }

    void invalidSelectionDoesNotChangeModel()
    {
        EdgeSelectionModel model;
        model.resetForEdges(3, {});

        QVERIFY(!model.setSelected(-1, true));
        QVERIFY(!model.setSelected(3, true));
        QCOMPARE(model.rowCount(), 3);
        QCOMPARE(model.data(model.index(0, 0), EdgeSelectionModel::SelectedRole).toBool(), false);
    }

    void handlesLargeSyntheticModels()
    {
        EdgeSelectionModel model;
        model.resetForEdges(10000, {0, 4999, 9999});

        QCOMPARE(model.rowCount(), 10000);
        QCOMPARE(model.data(model.index(0, 0), EdgeSelectionModel::SelectedRole).toBool(), true);
        QCOMPARE(model.data(model.index(4999, 0), EdgeSelectionModel::SelectedRole).toBool(), true);
        QCOMPARE(model.data(model.index(9999, 0), EdgeSelectionModel::SelectedRole).toBool(), true);
        QVERIFY(model.setSelected(5000, true));
        QCOMPARE(model.data(model.index(5000, 0), EdgeSelectionModel::SelectedRole).toBool(), true);
    }

    void resetToZeroClearsAllRows()
    {
        EdgeSelectionModel model;
        model.resetForEdges(180, {0, 12, 179});
        model.resetForEdges(0, {});

        QCOMPARE(model.rowCount(), 0);
        QCOMPARE(model.count(), 0);
    }
};

QTEST_GUILESS_MAIN(EdgeSelectionModelTest)
#include "tst_edge_selection_model.moc"
