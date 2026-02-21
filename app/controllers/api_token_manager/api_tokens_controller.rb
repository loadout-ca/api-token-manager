module ApiTokenManager
  class ApiTokensController < ApplicationController
    before_action :set_token, only: [:show, :destroy, :regenerate]

    # GET /api_tokens
    def index
      @tokens = ApiToken.order(created_at: :desc)
    end

    # GET /api_tokens/new
    def new
      @token = ApiToken.new
    end

    # POST /api_tokens
    def create
      @token = ApiToken.new(token_params)

      if @token.save
        redirect_to @token, notice: "API token created successfully"
      else
        render :new, status: :unprocessable_entity
      end
    end

    # GET /api_tokens/:id
    def show
    end

    # POST /api_tokens/:id/regenerate
    def regenerate
      old_token = @token.masked_token
      @token.regenerate!
      redirect_to @token, notice: "Token regenerated successfully"
    end

    # DELETE /api_tokens/:id
    def destroy
      @token.destroy
      redirect_to api_tokens_url, notice: "Token deleted successfully"
    end

    private

    def set_token
      @token = ApiToken.find(params[:id])
    end

    def token_params
      params.require(:api_token).permit(:name, :owner_id, :owner_type)
    end
  end
end
