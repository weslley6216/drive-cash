module VoiceTranscriptionResponse
  extend ActiveSupport::Concern

  private

  def respond_with_transcription(result)
    if result.success?
      render json: { text: result.text }
    else
      render json: { error: result.error }, status: :unprocessable_content
    end
  end
end
