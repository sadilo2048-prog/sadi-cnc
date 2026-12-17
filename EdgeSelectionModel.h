#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QVector>

class EdgeSelectionModel final : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
    enum Role {
        EdgeIndexRole = Qt::UserRole + 1,
        SelectedRole
    };
    Q_ENUM(Role)

    explicit EdgeSelectionModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int count() const { return m_selected.size(); }
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE void resetForEdges(int edgeCount, const QVariantList &selectedIndexes);
    Q_INVOKABLE bool setSelected(int edgeIndex, bool selected);

signals:
    void countChanged();

private:
    QVector<quint8> m_selected;
};
