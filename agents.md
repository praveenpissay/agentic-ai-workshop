# ShopEasy Data Analyst Agent: Multi-Agent Architecture

This document describes the multi-agent system architecture designed to power the ShopEasy Data Analyst Dashboard. The dashboard acts as a coordination host that orchestrates five specialized agents to ingest data, recommend chart visuals, aggregate business metrics, build charts, and generate strategic insights.

---

## Agent Architecture Map

```mermaid
graph TD
    User([User URL & Questions]) --> IngestionAgent[Data Ingestion Agent]
    
    IngestionAgent -->|1. Parses CSV & Infers Schema| SchemaPreview[Schema & Sample Rows]
    SchemaPreview -->|2. Confirms Schema| User
    
    User -->|3. Submits 1-5 Questions| PlannerAgent[Chart Planner Agent]
    PlannerAgent -->|4. Recommends configs via LLM| RecommendCard[Editable Chart Config Cards]
    RecommendCard -->|5. Edits & Confirms Configs| User
    
    User -->|6. Triggers Execution Pipeline| KPIAgent[KPI Aggregator Agent]
    User -->|6. Triggers Execution Pipeline| VisualAgent[Chart Visualizer Agent]
    
    KPIAgent -->|7. Computes Dynamic Metrics| KPICards[KPI Summary Cards]
    VisualAgent -->|8. Renders interactive charts| Charts[Dynamic Chart Sections]
    
    Charts & KPICards -->|9. Formulates context| InsightAgent[Insight Generator Agent]
    InsightAgent -->|10. Streams insights via LLM| InsightPanel[AI Strategic Insights Section]
```

---

## Agent Definitions

### 1. Data Ingestion Agent
*   **Role**: Handles data procurement, validation, cleansing, and parsing.
*   **Primary Tasks**:
    *   Fetch CSV content from a user-provided Google Sheets URL.
    *   Verify request structure and check for HTTP errors.
    *   Parse rows using a robust client-side streaming parser (e.g. PapaParse).
    *   Infer column types (`Date`, `Number`, `Category`, `Text`) dynamically.
    *   Detect date ranges using a strict `DD-MM-YYYY` date-parsing engine.
    *   Produce a 3-row sample preview, schema definitions, and total count.
*   **Output**: Schema JSON object and first 3 sample rows.

### 2. Chart Planner Agent
*   **Role**: Translates plain-English business questions into visual design plans.
*   **Primary Tasks**:
    *   Incorporate the user-supplied dataset schema (column names and inferred types).
    *   Analyze up to 5 business questions entered by the user.
    *   Call Google Gemini 2.5 Flash to recommend:
        *   `Chart Type` (e.g. bar, line, donut, scatter).
        *   `X-Axis Column` (must match an actual data column).
        *   `Y-Axis Column` (must match an actual data column).
        *   `Reasoning` (plain-English justification for why the chart works).
*   **Output**: Config mapping array of chart suggestions.

### 3. KPI Aggregator Agent
*   **Role**: Summarizes metrics and computes high-level executive performance indicators.
*   **Primary Tasks**:
    *   Process the parsed dataset dynamically.
    *   Scan for relevant target columns (e.g. searches for variations of "Revenue", "Sales", "Price", "Order ID", "Delivery Time", "Days", "Shipment", etc.).
    *   Calculate essential metrics dynamically:
        *   **Total Revenue** (sum of numeric currency values).
        *   **Total Orders** (count of total rows or unique order identifiers).
        *   **Average Delivery Days** (average of shipment/delivery duration numbers).
    *   Compute context-specific auxiliary metrics if matching columns exist (e.g. Avg Order Value, top categories).
*   **Output**: Unified KPI stats object.

### 4. Chart Visualizer Agent
*   **Role**: Renders responsive visual widgets.
*   **Primary Tasks**:
    *   Process the user-confirmed chart configurations (mapped to actual columns).
    *   Extract, group, aggregate, or sort the dataset rows based on the requested axes.
    *   Build responsive chart instances dynamically using Chart.js or equivalent interactive graphic renderer.
    *   Support custom styling (smooth gradients, high-contrast markers, premium themes).
*   **Output**: DOM-attached interactive charts displaying aggregated data.

### 5. Insight Generator Agent
*   **Role**: Formulates strategic conclusions for business executives.
*   **Primary Tasks**:
    *   Gather aggregated dataset context (KPI metrics, chart data series, schema structures, and business questions).
    *   Construct a comprehensive business prompt with context data.
    *   Call the Gemini 2.5 Flash API with streaming enabled.
    *   Stream response content bullet by bullet directly to the UI panel in real-time.
    *   Enforce constraints:
        *   No technical jargon or Excel talk.
        *   Maximum 5 key business insights.
        *   Each insight must link a specific category/dimension to a numeric metric.
        *   Provide action-oriented statements (Problem -> Recommendation).
*   **Output**: Real-time streamed actionable business insight bullet points.

---

## Collaboration & Execution Order

1.  **Preparation Phase**:
    *   **Data Ingestion Agent** initializes the pipeline by processing the URL.
2.  **Configuration Phase**:
    *   User inputs business questions.
    *   **Chart Planner Agent** produces initial chart settings using Gemini 2.5 Flash.
    *   User fine-tunes configurations using interactive dropdowns.
3.  **Execution Phase (Triggered after Config Confirmation)**:
    *   **KPI Aggregator Agent** runs concurrently with the **Chart Visualizer Agent** to compile numerical summaries and build final layouts.
    *   The Agent Status Panel tracks state transitions in real time (`Waiting`, `Running`, `Complete`, `Failed`).
4.  **Strategic Output Phase**:
    *   Once charts and KPIs are rendered, the **Insight Generator Agent** starts streaming final actionable findings using Gemini 2.5 Flash.
