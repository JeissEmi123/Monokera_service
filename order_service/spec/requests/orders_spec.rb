require "rails_helper"

RSpec.describe "Orders API", type: :request do
  before do
    ENV["CUSTOMER_SERVICE_URL"] = "http://customer.test"
  end

  describe "POST /orders" do
    it "creates an order (201) and returns customer snapshot" do
      stub_request(:get, "http://customer.test/customers/1")
        .to_return(
          status: 200,
          body: {
            id: 1,
            customer_name: "Ana Gomez",
            address: "Calle 123, Bogota",
            orders_count: 0
          }.to_json,
          headers: { "Content-Type" => "application/json" }
        )

      post "/orders", params: {
        order: {
          customer_id: 1,
          product_name: "Mouse",
          quantity: 2,
          price: "19.99",
          currency: "COP",
          status: "created"
        }
      }

      expect(response).to have_http_status(:created)
      json = JSON.parse(response.body)
      expect(json["customer_snapshot"]["customer_name"]).to eq("Ana Gomez")
      expect(json["customer_snapshot"]["address"]).to eq("Calle 123, Bogota")
      expect(json["price_cents"]).to eq(1999)
    end

    it "accepts a non-nested payload (order params at root)" do
      stub_request(:get, "http://customer.test/customers/1")
        .to_return(
          status: 200,
          body: {
            id: 1,
            customer_name: "Ana Gomez",
            address: "Calle 123, Bogota",
            orders_count: 0
          }.to_json,
          headers: { "Content-Type" => "application/json" }
        )

      post "/orders", params: {
        customer_id: 1,
        product_name: "Teclado",
        quantity: 1,
        price: "50.00",
        currency: "COP",
        status: "created"
      }, as: :json

      expect(response).to have_http_status(:created)
      json = JSON.parse(response.body)
      expect(json["customer_snapshot"]["customer_name"]).to eq("Ana Gomez")
      expect(json["price_cents"]).to eq(5000)
    end

    it "returns 422 when customer does not exist" do
      stub_request(:get, "http://customer.test/customers/999")
        .to_return(status: 404, body: "", headers: { "Content-Type" => "application/json" })

      post "/orders", params: {
        order: {
          customer_id: 999,
          product_name: "Mouse",
          quantity: 1,
          price: "9.99",
          status: "created"
        }
      }

      expect(response).to have_http_status(422)
      json = JSON.parse(response.body)
      expect(json.dig("error", "code")).to eq("customer_not_found")
    end

    it "returns 503 on customer service timeout" do
      stub_request(:get, "http://customer.test/customers/1").to_timeout

      post "/orders", params: {
        order: {
          customer_id: 1,
          product_name: "Mouse",
          quantity: 1,
          price: "9.99",
          status: "created"
        }
      }

      expect(response).to have_http_status(:service_unavailable)
    end

    it "returns 503 on customer service 500" do
      stub_request(:get, "http://customer.test/customers/1")
        .to_return(status: 500, body: "boom", headers: { "Content-Type" => "text/plain" })

      post "/orders", params: {
        order: {
          customer_id: 1,
          product_name: "Mouse",
          quantity: 1,
          price: "9.99",
          status: "created"
        }
      }

      expect(response).to have_http_status(:service_unavailable)
    end
  end

  describe "GET /orders?customer_id=ID" do
    it "lists orders by customer_id" do
      create(:order, customer_id: 1)
      create(:order, customer_id: 2)

      get "/orders", params: { customer_id: 1 }

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json.length).to eq(1)
      expect(json.first["customer_id"]).to eq(1)
    end
  end
end
