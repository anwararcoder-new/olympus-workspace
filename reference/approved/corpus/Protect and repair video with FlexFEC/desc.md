A retransmission requires at least one round trip, which is often too long for real-time video. str0m will therefore implement FlexFEC (RFC 8627), both to protect the video it sends and to recover lost packets of the video it receives.

It will be disabled unless `CodecConfig::enable_flexfec(true)` is called. If enabled, str0m will offer it on all video m-lines, and it will accept it when the other side offers it. If it is agreed for an m-line, every video stream sent on that m-line will be protected by its own repair stream. Each video stream and its repair stream will appear together in an FEC-FR group in the SDP. For the Direct API, the repair stream for a given send stream can be set with `StreamTx::set_fec_ssrc(Some(ssrc))`. As there is no SDP there, FlexFEC is assumed to be agreed whenever it is enabled.

All repair packets sent by str0m will use the flexible mask. Each one will include the SSRC of the stream it repairs as a CSRC. If any single packet of a video frame is lost, it can then be recovered from the remaining packets of that frame and the repair packets sent for that frame.

str0m will reconstruct every lost packet for which the repair packets it has received give it enough information. That holds for every repair packet layout RFC 8627 allows, and for repair packets that cover several streams.

Once reconstructed, a packet will be identical to the one that was lost and will be handled like any received packet, apart from never being counted as a packet that actually arrived over the network. Repair packets will never be treated as media, and str0m will receive and send RTCP for each repair stream as it does for any other stream.
