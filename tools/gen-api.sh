#!/bin/sh
# Writes api.blood: interface ids and method positions, taken from vendor/winrt-api.txt.
cd "$(dirname "$0")/.." || exit 1
X=Microsoft.UI.Xaml
L="$X.IApplication $X.IApplicationStatics $X.IApplicationFactory $X.IApplicationOverrides $X.IWindow $X.IWindow2 $X.IWindowFactory
$X.Markup.IXamlReaderStatics $X.Markup.IXamlMetadataProvider $X.IResourceDictionary $X.IUIElement $X.IFrameworkElement $X.IRoutedEventArgs
$X.Controls.IListViewBase $X.Controls.IItemsControl $X.Controls.Primitives.ISelector $X.Controls.IContainerContentChangingEventArgs $X.Controls.IPanel
$X.Controls.ITextBlock $X.Controls.IImage $X.Controls.IContentControl $X.Controls.Primitives.IButtonBase $X.Controls.ITabView $X.Controls.ITabViewItem
$X.Controls.ITabViewTabCloseRequestedEventArgs $X.Controls.IAutoSuggestBox $X.Controls.IMenuFlyout $X.Controls.IMenuFlyoutItem $X.Controls.IMenuFlyoutSubItem
$X.Controls.Primitives.IFlyoutBase $X.Controls.IControl $X.Controls.IGrid $X.Controls.IColumnDefinition $X.Controls.ITextBox $X.Input.IKeyRoutedEventArgs
$X.Input.IRightTappedRoutedEventArgs $X.Input.IPointerRoutedEventArgs $X.Media.Imaging.IWriteableBitmap $X.Media.Imaging.IWriteableBitmapFactory
$X.Controls.Primitives.IDragDeltaEventArgs $X.Controls.Primitives.IThumb $X.Controls.Primitives.ISelectorItem $X.Controls.IScrollViewer
$X.Controls.IContentPresenter $X.Controls.IBorder $X.Media.IVisualTreeHelperStatics $X.Controls.IToolTipServiceStatics $X.Automation.IAutomationPropertiesStatics
$X.Controls.IItemContainerMapping $X.Controls.IVariableSizedWrapGrid $X.Controls.IVariableSizedWrapGridStatics $X.Controls.ICommandBarFlyout $X.Controls.IImageIconSource $X.Controls.Primitives.IFlyoutShowOptions $X.Controls.Primitives.IFlyoutShowOptionsFactory $X.Input.ITappedRoutedEventArgs $X.Controls.IDragItemsStartingEventArgs $X.Controls.IFontIcon $X.Controls.IImageIcon $X.Controls.IAppBarButton $X.Controls.IIconElement $X.Controls.IButton $X.Controls.ITabViewTabDroppedOutsideEventArgs $X.Data.ICollectionViewSource $X.Controls.Primitives.IScrollBar $X.Controls.IItemsWrapGrid $X.Controls.IRichEditBox $X.Controls.Primitives.IPopup Microsoft.UI.Text.ITextDocument Microsoft.UI.Text.ITextParagraphFormat Microsoft.UI.Text.ITextRange Microsoft.UI.Input.IPointerPoint Microsoft.UI.Input.IPointerPointProperties $X.Media.IGeneralTransform
Microsoft.UI.Windowing.IAppWindow Microsoft.UI.Dispatching.IDispatcherQueue Microsoft.UI.Dispatching.IDispatcherQueueTimer Windows.Foundation.IPropertyValueStatics Windows.Foundation.IPropertyValue"
{
  echo '/// WinRT interface ids and method positions. Written by tools/gen-api.sh; do not edit.'
  echo 'namespace winda.api'
  echo
  for n in $L; do
    awk -v n="$n" '
      function up(s) { gsub(/\./, "_", s); r = ""; for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); p = substr(s, i - 1, 1); q = substr(s, i + 1, 1); if (i > 1 && c ~ /[A-Z]/ && p != "_" && (p ~ /[a-z0-9]/ || q ~ /[a-z]/)) r = r "_"; r = r toupper(c) } return r }
      /^[a-z]/ { on = ($1 == "interface" && $2 == n); if (on) { m = split(n, a, "."); b = up(substr(a[m], 2)); print "pub const " b ": str = \"" $3 "\"" } next }
      on { s = $2; sub(/\(.*/, "", s); if (s !~ /^remove_/) print "pub const " b "_" up(s) ": u64 = " $1 }' vendor/winrt-api.txt
  done
} | awk '!/^pub const/ || !seen[$3]++' > api.blood
