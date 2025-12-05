//
//  OnlineSourceImageView.swift
//  ImagePlaygroundExamples
//

import ImagePlayground
import SwiftUI
import UniformTypeIdentifiers

@available(iOS 18.4, macOS 15.4, *)
struct OnlineSourceImageView: View {
    @Environment(\.supportsImagePlayground) private var supportsImagePlayground
    @State private var isImagePlaygroundPresented: Bool = false
    @State private var generatedImageURL: URL?
    @State private var sourceImage: Image?
    @State private var sourceImageURL: URL =  URL(filePath: "https://picsum.photos/1000")!
    @State private var isGeneratingImage: Bool = false
    
    var body: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Source Image").opacity(0.5)
                Group {
                    if let image = sourceImage {
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    } else {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                            .scaleEffect(1.5)
                    }
                }
                .frame(width: 200, height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            
            Button(action: reset) {
                Text("Reset")
            }

            Divider()
                .padding(.vertical, 10)
            
            LocalImageView(imageURL: generatedImageURL)
            
            Button(action: generateImage) {
                        if isGeneratingImage {
                            ProgressView()
                        } else {
                            Text("Generate Image with ImagePlayground")
                        }
                    }
                    .disabled(!supportsImagePlayground || isGeneratingImage)
                }
                .padding(20)
        .downloadAndShareToolbar(url: generatedImageURL)
        .onAppear {
            loadImage()
        }
    }
    
    private func reset() {
        sourceImage = nil
        generatedImageURL = nil
        loadImage()
    }
    
    private func loadImage() {
           let urlString = "https://ca.slack-edge.com/E27SFGS2W-U077DN9U00Z-2296a377465a-512"
           guard let url = URL(string: urlString) else { return }
           
           // Store URL for ImageCreator usage
           sourceImageURL = url
           
           // Fetch image asynchronously
           Task {
               do {
                   let (data, _) = try await URLSession.shared.data(from: url)
                   if let image = Image(data: data) {
                       DispatchQueue.main.async {
                           self.sourceImage = image
                       }
                   }
               } catch {
                   print("Failed to load image: \(error)")
               }
           }
       }
    
    private func generateImage() {
          isGeneratingImage = true

          
          Task {
              do {
                  if #available(macOS 15.4, iOS 18.1, *) {
                      do {
                          let (data, response) = try await URLSession.shared.data(from: sourceImageURL)
                          // Validate response status code
                          if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
                              print("Invalid response: \(httpResponse.statusCode)")
                              DispatchQueue.main.async {
                                  isGeneratingImage = false
                              }
                              return }

                                         print("Successfully fetched image from URL")

                                     } catch {
                                         print("Error fetching image data: \(error)")
                                         DispatchQueue.main.async {
                                             isGeneratingImage = false
                                         }
                                         return
                                     }
                  
                    
                          let creator = try await ImageCreator()
            
                      guard let style = creator.availableStyles.first else { return }
    
                      let images = creator.images(
                        for: [.text("A cat wearing mittens."), .image(sourceImageURL)!],
                        style: style,
                        limit: 1
                      )
                      
                      // Process generated images
                      for try await createdImage in images {
                          let localURL = saveCGImageToFile(cgImage: createdImage.cgImage ); DispatchQueue.main.async {
                              self.generatedImageURL = localURL
                          }
                      }
                  }

              } catch ImageCreator.Error.notSupported {
                  print("Image creation not supported on the current device.")
              } catch {
                  print("Error generating image: \(error)")
              }
              
              DispatchQueue.main.async {
                  isGeneratingImage = false
              }
          }
      }
    
    private func saveCGImageToFile(cgImage: CGImage) -> URL? {
         let tempDirectory = FileManager.default.temporaryDirectory
         let fileURL = tempDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("png") as CFURL
         
        guard let imageDestination = CGImageDestinationCreateWithURL(fileURL, UTType.png.identifier as CFString, 1, nil) else {
             return nil
         }
         
         CGImageDestinationAddImage(imageDestination, cgImage, nil)
         if CGImageDestinationFinalize(imageDestination) {
             return fileURL as URL
         } else {
             return nil
         }
     }
    
    var tapText: String {
        if supportsImagePlayground {
            return "Tap here to display Image Playground"
        } else {
            return "Image Playground not supported"
        }
    }
}

@available(iOS 18.4, macOS 15.4, *)
#Preview {
    OnlineSourceImageView()
}
