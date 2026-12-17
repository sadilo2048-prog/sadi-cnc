#include "EdgeSelectionModel.h"

#include <QSet>

EdgeSelectionModel::EdgeSelectionModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int EdgeSelectionModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_selected.size();
}

QVariant EdgeSelectionModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_selected.size())
        return {};

    switch (role) {
    case EdgeIndexRole:
        return index.row();
    case SelectedRole:
        return m_selected.at(index.row()) != 0;
    default:
        return {};
    }
}

QHash<int, QByteArray> EdgeSelectionModel::roleNames() const
{
    return {
        {EdgeIndexRole, "edgeIndex"},
        {SelectedRole, "selected"}
    };
}

void EdgeSelectionModel::resetForEdges(int edgeCount, const QVariantList &selectedIndexes)
{
    const int safeCount = qMax(0, edgeCount);
    QSet<int> selected;
    selected.reserve(selectedIndexes.size());
    for (const QVariant &value : selectedIndexes) {
        bool ok = false;
        const int index = value.toInt(&ok);
        if (ok && index >= 0 && index < safeCount)
            selected.insert(index);
    }

    beginResetModel();
    m_selected.resize(safeCount);
    for (int i = 0; i < safeCount; ++i)
        m_selected[i] = selected.contains(i) ? 1 : 0;
    endResetModel();
    emit countChanged();
}

bool EdgeSelectionModel::setSelected(int edgeIndex, bool selected)
{
    if (edgeIndex < 0 || edgeIndex >= m_selected.size())
        return false;

    const quint8 value = selected ? 1 : 0;
    if (m_selected.at(edgeIndex) == value)
        return true;

    m_selected[edgeIndex] = value;
    const QModelIndex changed = index(edgeIndex, 0);
    emit dataChanged(changed, changed, {SelectedRole});
    return true;
}
