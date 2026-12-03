class ChatController < ApplicationController
  include ChatSession
  include CajuMonthlyLimit
  include VoiceTranscriptionResponse
  include SweepsNotifications

  sweeps_notifications only: :confirm

  def index
    render Chat::IndexView.new(messages: chat_history)
  end

  def transcribe
    return respond_with_caju_limit if caju_limit_reached?

    respond_with_transcription(Ai::Transcriber.call(params[:audio]))
  end

  def message
    user_text = params[:message].to_s.strip
    return head :bad_request if user_text.blank?
    return respond_with_caju_limit if caju_limit_reached?

    add_to_history(Chat::Message.from_user(user_text, voice: params[:voice].present?))

    result = Ai::ParserService.new(messages: chat_history, today: Date.current, user: current_user).call
    count_caju_message(result)
    result = start_preview_queue(result)
    add_to_history(Chat::Message.from_result(result, fallback_content: t('chat.history.preview_sent')))

    respond_with_message(user_text: user_text, result: result)
  end

  def confirm
    return respond_with_duplicate_submit unless consume_preview_nonce(params[:confirm_nonce])

    tool = Ai::Tools::Registry.find(params[:record_action])
    record_params = Chat::Payload.permit(params[:record], tool&.permitted_keys || [])
    persister = Chat::RecordPersister.for(params[:record_action])
    respond_with_confirm_result(persister.persist(record_params, user: current_user), record_params: record_params)
  end

  def cancel_preview
    return respond_with_duplicate_submit unless consume_preview_nonce(params[:confirm_nonce])

    record_preview_cancellation
    respond_with_cancel_result
  end

  def clear
    clear_history
    redirect_to chat_root_path
  end
end
