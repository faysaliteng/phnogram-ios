import Foundation
import UIKit
import Display
import AsyncDisplayKit
import SwiftSignalKit
import ItemListUI

/// The system's wheels for a day and a time, as a row of a list.
final class PhnoDateItem: ListViewItem, ItemListItem {
    let timestamp: Int32
    let isDark: Bool
    let sectionId: ItemListSectionId
    let updated: (Int32) -> Void
    let isAlwaysPlain: Bool = true
    
    init(timestamp: Int32, isDark: Bool, sectionId: ItemListSectionId, updated: @escaping (Int32) -> Void) {
        self.timestamp = timestamp
        self.isDark = isDark
        self.sectionId = sectionId
        self.updated = updated
    }
    
    func nodeConfiguredForParams(async: @escaping (@escaping () -> Void) -> Void, params: ListViewItemLayoutParams, synchronousLoads: Bool, neighbors: ListViewItemNeighbors, completion: @escaping (ListViewItemNode, @escaping () -> (Signal<Void, NoError>?, (ListViewItemApply) -> Void)) -> Void) {
        async {
            let node = PhnoDateItemNode()
            let layout = self.layout(params: params)
            node.contentSize = layout.contentSize
            node.insets = layout.insets
            Queue.mainQueue().async {
                completion(node, {
                    return (nil, { _ in node.apply(item: self, params: params) })
                })
            }
        }
    }
    
    func updateNode(async: @escaping (@escaping () -> Void) -> Void, node: @escaping () -> ListViewItemNode, params: ListViewItemLayoutParams, neighbors: ListViewItemNeighbors, animation: ListViewItemUpdateAnimation, completion: @escaping (ListViewItemNodeLayout, @escaping (ListViewItemApply) -> Void) -> Void) {
        Queue.mainQueue().async {
            guard let node = node() as? PhnoDateItemNode else {
                assertionFailure()
                return
            }
            completion(self.layout(params: params), { _ in node.apply(item: self, params: params) })
        }
    }
    
    private func layout(params: ListViewItemLayoutParams) -> ListViewItemNodeLayout {
        return ListViewItemNodeLayout(contentSize: CGSize(width: params.width, height: PhnoDateItemNode.height), insets: UIEdgeInsets())
    }
}

private final class PhnoDateItemNode: ListViewItemNode {
    static let height: CGFloat = 216.0
    
    /// Made with the first `apply`, which is on the main thread; the node itself is not.
    private var picker: UIDatePicker?
    private var item: PhnoDateItem?
    
    init() {
        super.init(layerBacked: false)
    }
    
    func apply(item: PhnoDateItem, params: ListViewItemLayoutParams) {
        self.item = item
        let picker: UIDatePicker
        if let current = self.picker {
            picker = current
        } else {
            picker = UIDatePicker()
            picker.datePickerMode = .dateAndTime
            if #available(iOS 13.4, *) {
                picker.preferredDatePickerStyle = .wheels
            }
            picker.addTarget(self, action: #selector(self.dateChanged), for: .valueChanged)
            self.view.addSubview(picker)
            self.picker = picker
        }
        if #available(iOS 13.0, *) {
            picker.overrideUserInterfaceStyle = item.isDark ? .dark : .light
        }
        // Setting the date it already has would stop wheels that are still turning.
        if Int32(picker.date.timeIntervalSince1970) != item.timestamp {
            picker.date = Date(timeIntervalSince1970: Double(item.timestamp))
        }
        picker.frame = CGRect(x: params.leftInset, y: 0.0, width: max(1.0, params.width - params.leftInset - params.rightInset), height: PhnoDateItemNode.height)
    }
    
    @objc private func dateChanged() {
        if let picker = self.picker {
            self.item?.updated(Int32(picker.date.timeIntervalSince1970))
        }
    }
}
