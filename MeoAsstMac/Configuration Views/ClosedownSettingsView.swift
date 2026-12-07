//
//  ClosedownSettingsView.swift
//  MAA
//
//  Created for the local AVD named maa.
//

import SwiftUI

struct ClosedownSettingsView: View {
    @AppStorage(LocalAvd.closeAfterRunKey) private var closeLocalAvdAfterRun = true

    var body: some View {
        Form {
            Text("请确保这是最后一个任务")
                .font(.caption)
                .foregroundStyle(.secondary)

            Toggle("任务结束后关闭模拟器", isOn: $closeLocalAvdAfterRun)

            Text("只关闭本机的 AVD maa。游戏本身仍由这个任务关闭。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

struct ClosedownSettingsView_Previews: PreviewProvider {
    static var previews: some View {
        ClosedownSettingsView()
    }
}
