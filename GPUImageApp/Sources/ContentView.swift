import GPUImage
import SwiftUI
import UIKit

struct MetalPreview: UIViewRepresentable {
    let pipeline: CameraPipeline

    func makeUIView(context: Context) -> RenderView {
        let view = RenderView(frame: .zero, device: nil)
        view.backgroundColor = .black
        view.isUserInteractionEnabled = false
        pipeline.start(renderView: view)
        return view
    }

    func updateUIView(_ uiView: RenderView, context: Context) {}
}

struct ContentView: View {
    @StateObject private var pipeline = CameraPipeline()
    @State private var selectedGroup: String = FilterCatalog.groups[1]

    private var groupItems: [FilterItem] {
        FilterCatalog.items(in: selectedGroup)
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()

            MetalPreview(pipeline: pipeline)
                .aspectRatio(CGSize(width: 9, height: 16), contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Spacer()
                if let toast = pipeline.toast {
                    Text(toast)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.black.opacity(0.65))
                        .cornerRadius(16)
                        .padding(.bottom, 10)
                }
                controls
            }
        }
        .preferredColorScheme(.dark)
        .statusBar(hidden: true)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("GPUImage")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text(pipeline.status)
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.7))
            }
            Spacer()
            Button {
                pipeline.flipCamera()
            } label: {
                Image(systemName: "camera.rotate")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
    }

    private var controls: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FilterCatalog.groups, id: \.self) { group in
                        Button {
                            selectedGroup = group
                            if group == "原图", let first = FilterCatalog.items(in: group).first {
                                pipeline.selectFilter(first)
                            }
                        } label: {
                            Text(group)
                                .font(.system(size: 13, weight: selectedGroup == group ? .semibold : .regular))
                                .foregroundColor(selectedGroup == group ? .black : .white)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 6)
                                .background(selectedGroup == group ? Color.white : Color.white.opacity(0.14))
                                .cornerRadius(14)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(groupItems) { item in
                        Button {
                            pipeline.selectFilter(item)
                        } label: {
                            Text(item.name)
                                .font(.system(size: 12, weight: pipeline.currentFilterID == item.id ? .semibold : .regular))
                                .foregroundColor(pipeline.currentFilterID == item.id ? .black : .white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(pipeline.currentFilterID == item.id ? Color(red: 0.35, green: 0.85, blue: 0.95) : Color.white.opacity(0.12))
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            if let range = pipeline.currentItem.paramRange, let title = pipeline.currentItem.paramTitle {
                VStack(spacing: 4) {
                    HStack {
                        Text(title)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.85))
                        Spacer()
                        Text(String(format: "%.2f", pipeline.paramValue))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    Slider(value: $pipeline.paramValue, in: range)
                        .tint(Color(red: 0.35, green: 0.85, blue: 0.95))
                        .onChange(of: pipeline.paramValue) { newValue in
                            pipeline.updateParam(newValue)
                        }
                }
                .padding(.horizontal, 20)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pipeline.currentItem.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Text("已保存 \(pipeline.savedCount) 张")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(width: 96)

                Spacer()

                Button {
                    pipeline.capture()
                } label: {
                    ZStack {
                        Circle()
                            .stroke(Color.white, lineWidth: 3)
                            .frame(width: 68, height: 68)
                        Circle()
                            .fill(pipeline.isCapturing ? Color.gray : Color.white)
                            .frame(width: 56, height: 56)
                    }
                }
                .disabled(pipeline.isCapturing)

                Spacer()

                Text("Metal")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.6))
                    .frame(width: 96, alignment: .trailing)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
        .padding(.top, 10)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [Color.black.opacity(0.0), Color.black.opacity(0.82)]),
                startPoint: .top, endPoint: .bottom
            )
        )
    }
}
