// Paint-time elision for project tables. No private Octave graphics headers.
#include <octave/oct.h>
#include <octave/interpreter.h>
#include <QApplication>
#include <QEvent>
#include <QHeaderView>
#include <QHelpEvent>
#include <QMetaObject>
#include <QTableWidget>
#include <QSet>
#include <QToolTip>
#include <QThread>
#include <QVariant>
#include <string>
#include <vector>

// Reassert the policy after widget updates and before painting, entirely on the
// GUI thread. Never round-trip through an interpreter property listener here.
class SingleLineTableGuard : public QObject
{
public:
  explicit SingleLineTableGuard (QTableWidget *table)
    : QObject (table), m_table (table)
  {
    setObjectName ("waterMirrorSingleLineGuard");
    table->viewport ()->installEventFilter (this);
    enforce ();
  }
protected:
  bool eventFilter (QObject *object, QEvent *event) override
  {
    if (event->type () == QEvent::ToolTip)
      {
        auto *help = static_cast<QHelpEvent *> (event);
        const QModelIndex index = m_table->indexAt (help->pos ());
        const QString text = index.data ().toString ();
        if (index.isValid () && ! text.isEmpty ())
          QToolTip::showText (help->globalPos (), text, m_table->viewport ());
        else
          QToolTip::hideText ();
        return true;
      }
    if (event->type () == QEvent::Paint || event->type () == QEvent::Show)
      enforce ();
    return QObject::eventFilter (object, event);
  }
private:
  void enforce ()
  {
    if (m_table->wordWrap ()) m_table->setWordWrap (false);
    if (m_table->textElideMode () != Qt::ElideRight)
      m_table->setTextElideMode (Qt::ElideRight);
  }
  QTableWidget *m_table;
};

// The tooltip graphics property survives a widget rebuild; a dynamic QObject
// property does not. Reinstall the policy on replacement widgets before paint.
class TablePolicyRegistry : public QObject
{
public:
  explicit TablePolicyRegistry (QApplication *app) : QObject (app)
  { app->installEventFilter (this); }
  bool add (const QString& token)
  {
    const bool fresh = ! m_tokens.contains (token);
    m_tokens.insert (token); return fresh;
  }
  void configure (QTableWidget *table)
  {
    const QString token = table->toolTip ();
    if (! m_tokens.contains (token)) return;
    if (! table->findChild<QObject *> ("waterMirrorSingleLineGuard"))
      new SingleLineTableGuard (table);
    if (table->wordWrap ()) table->setWordWrap (false);
    if (table->textElideMode () != Qt::ElideRight)
      table->setTextElideMode (Qt::ElideRight);
    table->setProperty ("waterMirrorTableId", token);
  }
protected:
  bool eventFilter (QObject *object, QEvent *event) override
  {
    if (event->type () == QEvent::ToolTipChange || event->type () == QEvent::Polish
        || event->type () == QEvent::Show || event->type () == QEvent::Paint
        || event->type () == QEvent::ToolTip)
      {
        if (auto *widget = qobject_cast<QWidget *> (object))
          {
            QTableWidget *table = nullptr;
            for (QWidget *parent = widget; parent && ! table; parent = parent->parentWidget ())
              table = qobject_cast<QTableWidget *> (parent);
            if (table && m_tokens.contains (table->toolTip ()))
              {
                configure (table);
                // Headers/editors must never show the internal identity token.
                // Cell tooltips are supplied by the viewport's guard instead.
                if (event->type () == QEvent::ToolTip && widget != table->viewport ())
                  { QToolTip::hideText (); return true; }
              }
          }
      }
    return QObject::eventFilter (object, event);
  }
private:
  QSet<QString> m_tokens;
};
static TablePolicyRegistry *registry = nullptr;

DEFMETHOD_DLD (water_mirror_qt_table, interp, args, ,
           "Configure/query a project Qt table; optional column and width resize it.")
{
  if (args.length () < 1 || args.length () > 3)
    print_usage ();
  const QString token = QString::fromStdString (args(0).string_value ());
  const int column = args.length () == 3 ? args(1).int_value () - 1 : -1;
  const int width = args.length () == 3 ? args(2).int_value () : 0;
  const QString snapshot = args.length () == 2
    ? QString::fromStdString (args(1).string_value ()) : QString ();
  auto *app = qobject_cast<QApplication *> (QCoreApplication::instance ());
  if (! app)
    error ("water_mirror_qt_table: Qt application is unavailable");
  // The table owns callbacks into this module; keep their code loaded until
  // Octave exits. Source updates therefore require a fresh Octave process.
  interp.mlock ();
  if (token == "__water_mirror_shutdown__")
    {
      auto cleanup = [app] () {
        for (QWidget *window : QApplication::topLevelWidgets ())
          for (QTableWidget *table : window->findChildren<QTableWidget *> ())
            delete table->findChild<QObject *> ("waterMirrorSingleLineGuard");
        delete registry; registry = nullptr;
      };
      if (app->thread () == QThread::currentThread ()) cleanup ();
      else QMetaObject::invokeMethod (app, cleanup, Qt::BlockingQueuedConnection);
      return ovl (true);
    }
  bool found = false, wrap = true;
  std::vector<std::string> text, visible;
  std::vector<int> widths;
  // All widget access runs on Qt's GUI thread. Do not acquire Octave graphics
  // locks or invoke interpreter callbacks here (including during header drags).
  auto configure = [&] () {
    if (! registry) registry = new TablePolicyRegistry (app);
    const bool initial = registry->add (token);
    QTableWidget *chosen = nullptr;
    qint64 best = -1;
    for (QWidget *window : QApplication::topLevelWidgets ())
      {
        auto tables = window->findChildren<QTableWidget *> ();
        if (auto *root = qobject_cast<QTableWidget *> (window)) tables.append (root);
        for (QTableWidget *table : tables)
          {
            if (table->toolTip () == token
                || table->property ("waterMirrorTableId").toString () == token)
              {
                if (initial) registry->configure (table);
                // During a rebuild Qt may retain a hidden predecessor briefly.
                const qint64 score = qint64 (table->width ()) * table->height ()
                  + (table->isVisible () ? Q_INT64_C (1000000000) : 0);
                if (score > best) { best = score; chosen = table; }
              }
          }
      }
    if (chosen)
      {
        QTableWidget *table = chosen;
        found = true;
        if (column >= 0 && column < table->columnCount () && width > 0)
          table->horizontalHeader ()->resizeSection (column, width);
        if (! snapshot.isEmpty ()) table->grab ().save (snapshot);
        wrap = table->wordWrap ();
        for (int c = 0; c < table->columnCount (); ++c)
          {
            QString value = table->model ()->index (0, c).data ().toString ();
            widths.push_back (table->columnWidth (c));
            text.push_back (value.toStdString ());
            visible.push_back (table->fontMetrics ().elidedText (
                value, table->textElideMode (), qMax (0, table->columnWidth (c)-12))
                .toStdString ());
          }
      }
  };
  if (app->thread () == QThread::currentThread ())
    configure ();
  else
    QMetaObject::invokeMethod (app, configure, Qt::BlockingQueuedConnection);
  octave_scalar_map result;
  result.assign ("found", found);
  result.assign ("wordWrap", wrap);
  Cell full (1, text.size ()), shown (1, visible.size ());
  RowVector sizes (widths.size ());
  for (std::size_t c = 0; c < text.size (); ++c)
    {
      full(c) = text[c]; shown(c) = visible[c]; sizes(c) = widths[c];
    }
  result.assign ("text", full); result.assign ("visibleText", shown);
  result.assign ("widths", sizes);
  return ovl (result);
}
