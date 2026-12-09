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

            Text("只在这个任务跑完后关闭本机的 AVD maa。手动停止不会关游戏，也不会关模拟器。")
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
