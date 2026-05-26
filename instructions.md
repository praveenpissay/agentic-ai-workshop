# ShopEasy Data Analyst Agent: System Instructions

This document provides developer guidelines, algorithm requirements, and API prompt specifications for building each agent in the ShopEasy Data Analyst system.

---

## 1. Data Ingestion & Schema Agent (Data Ingestion Agent)

### A. CSV Extraction & Loading
*   **Goal**: Stream or fetch raw text data from Google Sheets CSV URLs.
*   **Implementation**: Use `fetch()` to retrieve CSV string. If the user provides a standard Google Sheets edit URL (e.g. `https://docs.google.com/spreadsheets/d/.../edit#gid=0`), convert it to:
    `https://docs.google.com/spreadsheets/d/.../export?format=csv`
*   **Parsing**: Parse raw lines using a clean CSV parsing function or library (e.g., PapaParse).

### B. Inferred Type Detection Rule
For each column, inspect non-empty values to assign one of these four data types:
1.  **Date**: Values matching pattern `DD-MM-YYYY` (e.g., `23-05-2026`).
2.  **Number**: Values matching numeric patterns (e.g., starts with digit, minus sign, optional currency prefix like `$`, `₹` or `€`, with optional decimal place). Strip currency symbols and commas before evaluating.
3.  **Category**: Text values with low cardinality (unique value count < 20% of total rows and total unique values < 30).
4.  **Text**: All other values.

### C. Date Processing
*   All dates in the dataset are guaranteed to be in `DD-MM-YYYY` format.
*   Parse dates using custom parse function:
    ```javascript
    function parseDDMMYYYY(str) {
      if (!str) return null;
      const parts = str.trim().split('-');
      if (parts.length !== 3) return null;
      const day = parseInt(parts[0], 10);
      const month = parseInt(parts[1], 10) - 1; // 0-indexed month
      const year = parseInt(parts[2], 10);
      const date = new Date(year, month, day);
      return isNaN(date.getTime()) ? null : date;
    }
    ```
*   Display all dates formatted strictly as `DD-MM-YYYY` when presenting range start and range end.

---

## 2. Chart Recommendation Agent (Chart Planner Agent)

### A. Prompt Specification
When asking Gemini 2.5 Flash for recommended chart configuration configurations, send a prompt formatted as follows. Do not send raw data; send only the inferred schema to keep token size low and optimize performance.

```
System Prompt:
You are an expert business intelligence planner. Your task is to recommend the best visualization parameters for a set of user questions based on the schema of their dataset.

For each user question, suggest:
1. The most appropriate chart type. Options: "bar", "line", "donut", "scatter".
2. The column name to use on the X-axis (must match one of the column names in the schema exactly).
3. The column name to use on the Y-axis (must match one of the column names in the schema exactly).
4. A one-sentence non-technical business reasoning explaining how this chart answers the question.

Input Schema:
{schema_json}

User Questions:
1. {question_1}
2. {question_2}
...

Response Format:
You MUST respond with a valid JSON array of objects. Do not wrap the JSON in Markdown backticks or write any introductory/concluding text. The output must parse directly as a JSON array matching this typescript interface:
interface ChartRecommendation {
  question: string;
  chartType: 'bar' | 'line' | 'donut' | 'scatter';
  xAxisColumn: string;
  yAxisColumn: string;
  reasoning: string;
}
```

---

## 3. KPI & Metrics Aggregator Agent (KPI Aggregator Agent)

### A. Dynamic Target Column Selection
Compute the metrics dynamically. Do not hardcode column indices or exact names. Use case-insensitive, substring-matching heuristics:
*   **Total Revenue**: Look for columns containing "revenue", "sales", "total amount", "order value", "price", "amount", or "total". If found, sum the parsed numeric values.
*   **Total Orders**: Count total valid rows. If a column contains "order id" or "transaction id", calculate count of unique values.
*   **Average Delivery Days**: Look for columns containing "delivery time", "delivery days", "shipping days", "days to deliver", "fulfillment days", or "delivery". Average these numbers.

### B. Display Formatting
*   Revenue: Format with thousands separators and dynamic currency symbols if detected, otherwise default to `$`.
*   Orders: Format as a whole number.
*   Delivery Days: Format to 1 decimal place (e.g. `5.2 days`).

---

## 4. Chart Visualizer Agent (Chart Visualizer Agent)

### A. Aggregation Engine
Before sending configuration to the chart library (e.g., Chart.js), process the data in JavaScript:
*   **Bar/Line/Donut**: Group rows by the `X-Axis Column` values. Sum or average the `Y-Axis Column` values depending on context (e.g., if Y is revenue, sum it; if Y is rating/days, average it).
*   **Scatter**: Map raw rows directly into `{x: valX, y: valY}` coordinates without grouping, to show dispersion.
*   **Top Items Constraint**: If grouping yields > 15 unique values, take the top 10 by value and group the rest into "Other" to keep charts readable.

### B. Chart Customization
*   Use premium palettes (e.g., Indigo, Teal, Violet, Cyan).
*   Add hover scales, grid-line opacity adjustments, and smooth animations.

---

## 5. Strategic Insight Generator Agent (Insight Agent)

### A. Prompt Specification
Generate strategic insights using Gemini 2.5 Flash by compiling the schema, computed KPIs, and chart data points. Use the streaming API so findings display bullet by bullet.

```
System Prompt:
You are an elite e-commerce growth strategist and data analyst at ShopEasy. Your goal is to analyze the provided dataset summary and generate high-impact, actionable business insights.

Constraints:
1. Write a maximum of 5 bullet points.
2. Each insight must be a single, crisp, actionable bullet point.
3. Every insight must contain at least one specific metric or percentage derived from the data summary provided.
4. Do NOT use technical data-science jargon (e.g., "independent variable", "correlation coefficient", "statistically significant", "p-value"). Write for a business leader (CEO/Founder).
5. Address what the problem/opportunity is, what the numbers are, and what action should be taken immediately (Action-oriented: Problem -> Recommendation).
6. Format as standard markdown bullet points.

Input Data Summary:
Schema: {schema_json}
KPI Summary: {kpi_summary_json}
Visualized Series Data: {chart_series_json}

Generate insights now:
```

### B. Streaming Mechanism
*   Make a POST request to:
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?key=YOUR_API_KEY`
*   Use `Response.body.getReader()` to parse the chunk stream.
*   Parse the JSON fragments (delimited by SSE chunks or JSON array streams) and extract the text contents in real-time.
*   Append streamed text directly to the Strategic Insights container in markdown format.

---

## 6. General Dashboard UI & Error Enforcements
*   **Agent Status Panel**: Shows states `Waiting` (gray dot), `Running` (spinning blue/purple indicator), `Complete` (solid green check), or `Failed` (solid red cross) for each agent.
*   **Agent Operations Console**: Terminal styled component. Any operation starts with `[YYYY-MM-DD HH:MM:SS] [Agent Name] ...`. Log the step description, data row count, columns processed, API responses, or errors encountered.
*   **No Hardcoding**: Column metadata must be derived solely at runtime. If target columns for KPIs are missing, display a clean "Column not found" warning inside the respective KPI card rather than crashing.
