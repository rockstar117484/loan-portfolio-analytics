
import streamlit as st
import pandas as pd
import numpy as np
import plotly.express as px

# =====================================================
# PAGE CONFIG
# =====================================================

st.set_page_config(
    page_title="CreditPulse | Loan Portfolio Analytics",
    page_icon="📊",
    layout="wide",
    initial_sidebar_state="expanded"
)

DATA_FILE = "data/processed/hypothesis_testing_data.csv"

BLUE = "#48A9E8"
ORANGE = "#F0A44B"
GREEN = "#38B89B"
RED = "#E16D78"
PURPLE = "#A68AE0"

# =====================================================
# GLOBAL DESIGN
# =====================================================

st.markdown("""
<style>
    .stApp {
        background: #0D1520;
    }

    [data-testid="stSidebar"] {
        background: #111D2A;
        border-right: 1px solid #25364A;
    }

    .block-container {
        max-width: 1500px;
        padding-top: 1.6rem;
        padding-bottom: 3rem;
    }

    h1, h2, h3 {
        color: #F2F6FC !important;
        letter-spacing: -0.4px;
    }

    h1 {
        font-size: 2.15rem !important;
        font-weight: 750 !important;
    }

    h2 {
        font-size: 1.4rem !important;
        font-weight: 700 !important;
    }

    p, label, span {
        letter-spacing: 0.05px;
    }

    [data-testid="stMetric"] {
        background: #172637;
        border: 1px solid #293C50;
        border-radius: 13px;
        padding: 17px 18px;
        min-height: 112px;
    }

    [data-testid="stMetricLabel"] {
        color: #A9BDCF !important;
        font-size: 0.84rem;
    }

    [data-testid="stMetricValue"] {
        color: #F4F7FB !important;
        font-size: 1.7rem;
        font-weight: 750;
    }

    [data-testid="stMetricDelta"] {
        font-size: 0.78rem;
    }

    div[data-testid="stVerticalBlockBorderWrapper"] {
        border-color: #293C50;
        border-radius: 13px;
    }

    .hero {
        background: linear-gradient(115deg, #172F46, #172435 70%);
        border: 1px solid #2C4861;
        border-radius: 17px;
        padding: 25px 28px;
        margin-bottom: 22px;
    }

    .hero-kicker {
        color: #78C5F5;
        font-size: 0.76rem;
        font-weight: 750;
        letter-spacing: 1.6px;
    }

    .hero-sub {
        color: #B6C6D6;
        font-size: 0.91rem;
        margin-top: 5px;
    }

    .section-sub {
        color: #92A7BA;
        font-size: 0.87rem;
        margin-top: -9px;
        margin-bottom: 16px;
    }

    .insight-card {
        background: #172637;
        border: 1px solid #2B4157;
        border-left: 4px solid #48A9E8;
        padding: 16px 18px;
        border-radius: 10px;
        margin: 7px 0 15px 0;
        color: #DCE8F3;
        line-height: 1.6;
        font-size: 0.91rem;
    }

    .insight-title {
        color: #7FC9F5;
        font-size: 0.75rem;
        font-weight: 750;
        letter-spacing: 1px;
        margin-bottom: 5px;
    }

    .divider {
        border-top: 1px solid #28394B;
        margin: 28px 0;
    }

    .small-note {
        color: #8EA3B7;
        font-size: 0.77rem;
    }

    .stDownloadButton button {
        background: #1D638F;
        border: 1px solid #327BAA;
        color: white;
        border-radius: 8px;
    }
</style>
""", unsafe_allow_html=True)


# =====================================================
# LOAD DATA
# =====================================================

@st.cache_data
def load_data():
    data = pd.read_csv(DATA_FILE)

    numeric_columns = [
        "Status", "loan_amount", "income_clean",
        "calculated_ltv_pct", "dtir1", "rate_of_interest"
    ]

    for col in numeric_columns:
        if col in data.columns:
            data[col] = pd.to_numeric(data[col], errors="coerce")

    categorical_columns = [
        "loan_purpose", "Region", "risk_category",
        "credit_score_band", "construction_type"
    ]

    for col in categorical_columns:
        data[col] = data[col].fillna("Missing").astype(str)

    return data


try:
    df = load_data()
except Exception as e:
    st.error(f"Dataset could not be loaded: {e}")
    st.stop()


# =====================================================
# FILTERS
# =====================================================

st.sidebar.markdown("## Portfolio Controls")
st.sidebar.caption("Filter the portfolio to investigate specific segments.")

purposes = sorted(df["loan_purpose"].unique())
regions = sorted(df["Region"].unique())
statuses = sorted(df["Status"].dropna().unique())

selected_purposes = st.sidebar.multiselect(
    "Loan Purpose",
    purposes,
    default=purposes
)

selected_regions = st.sidebar.multiselect(
    "Region",
    regions,
    default=regions
)

selected_status = st.sidebar.multiselect(
    "Status",
    statuses,
    default=statuses
)

data = df[
    df["loan_purpose"].isin(selected_purposes)
    & df["Region"].isin(selected_regions)
    & df["Status"].isin(selected_status)
].copy()

st.sidebar.divider()
st.sidebar.metric("Selected Loans", f"{len(data):,}")
st.sidebar.caption("All categories, including missing values, are retained.")

if data.empty:
    st.warning("No records match the selected filters.")
    st.stop()


# =====================================================
# HELPER FUNCTIONS
# =====================================================

def fmt_money(value):
    if pd.isna(value):
        return "N/A"
    if abs(value) >= 1e9:
        return f"{value / 1e9:.2f} B"
    if abs(value) >= 1e6:
        return f"{value / 1e6:.2f} M"
    return f"{value:,.0f}"


def chart_style(fig, height=365):
    fig.update_layout(
        template="plotly_dark",
        height=height,
        paper_bgcolor="#172637",
        plot_bgcolor="#172637",
        font=dict(
            family="Arial",
            size=12,
            color="#DCE7F2"
        ),
        title_font=dict(
            size=15,
            color="#F1F6FC"
        ),
        margin=dict(l=22, r=22, t=58, b=35),
        legend_title_text="",
        hoverlabel=dict(
            bgcolor="#24384C",
            font_color="#FFFFFF"
        )
    )

    fig.update_xaxes(
        showgrid=False,
        zeroline=False,
        automargin=True
    )

    fig.update_yaxes(
        gridcolor="#2A3C50",
        zeroline=False,
        automargin=True
    )

    return fig


def insight(message):
    st.markdown(
        f"""
        <div class="insight-card">
            <div class="insight-title">WHAT THE DATA TELLS US</div>
            {message}
        </div>
        """,
        unsafe_allow_html=True
    )


def segment_table(data, dimension):
    result = (
        data.groupby(dimension)
        .agg(
            loans=("Status", "size"),
            status1_share=("Status", lambda x: (x == 1).mean() * 100),
            exposure=("loan_amount", "sum"),
            avg_loan=("loan_amount", "mean"),
            median_ltv=("calculated_ltv_pct", "median")
        )
        .reset_index()
    )

    result["portfolio_share"] = (
        result["loans"] / len(data) * 100
    )

    return result.sort_values("status1_share", ascending=False)


def section_heading(title, subtitle):
    st.markdown(f"## {title}")
    st.markdown(
        f'<div class="section-sub">{subtitle}</div>',
        unsafe_allow_html=True
    )


# =====================================================
# HERO HEADER
# =====================================================

st.markdown("""
<div class="hero">
    <div class="hero-kicker">
        CREDITPULSE &nbsp; / &nbsp; ANALYTICS PLATFORM
    </div>
    <h1 style="margin: 10px 0 3px 0;">
        Loan Portfolio Intelligence
    </h1>
    <div class="hero-sub">
        Portfolio performance, borrower segmentation and
        credit risk screening in one view.
    </div>
</div>
""", unsafe_allow_html=True)

st.caption(
    f"ANALYSIS PERIOD: 2019  |  "
    f"RECORDS IN CURRENT VIEW: {len(data):,}"
)


# =====================================================
# EXECUTIVE KPI SECTION
# =====================================================

total = len(data)
exposure = data["loan_amount"].sum()
average_loan = data["loan_amount"].mean()
average_ltv = data["calculated_ltv_pct"].mean()
status1_pct = (data["Status"] == 1).mean() * 100

st.markdown("### Portfolio at a Glance")

k1, k2, k3, k4, k5 = st.columns(5)

k1.metric("Total Loans", f"{total:,}")
k2.metric("Total Exposure", fmt_money(exposure))
k3.metric("Average Loan", fmt_money(average_loan))
k4.metric("Average LTV", f"{average_ltv:.1f}%")
k5.metric("Status 1 Share", f"{status1_pct:.1f}%")

st.markdown(
    '<div class="small-note">'
    'Loan amounts use the original dataset units. '
    'Status values are dataset labels.'
    '</div>',
    unsafe_allow_html=True
)

st.markdown('<div class="divider"></div>', unsafe_allow_html=True)


# =====================================================
# SECTION 1: PORTFOLIO COMPOSITION
# =====================================================

section_heading(
    "01  Portfolio Composition",
    "Understand where the portfolio is concentrated by lending purpose and geography."
)

left, right = st.columns(2)

with left:
    purpose = (
        data.groupby("loan_purpose")
        .agg(
            loans=("Status", "size"),
            exposure=("loan_amount", "sum")
        )
        .reset_index()
        .sort_values("exposure", ascending=True)
    )

    fig = px.bar(
        purpose,
        x="exposure",
        y="loan_purpose",
        orientation="h",
        text="loans",
        color="exposure",
        color_continuous_scale=["#254D70", "#48A9E8"],
        title="Loan Exposure by Purpose",
        labels={
            "exposure": "Total loan exposure",
            "loan_purpose": "Loan purpose",
            "loans": "Number of loans"
        }
    )

    fig.update_traces(
        texttemplate="%{text:,} loans",
        textposition="outside"
    )

    fig.update_layout(coloraxis_showscale=False)

    st.plotly_chart(
        chart_style(fig),
        use_container_width=True
    )

with right:
    region = (
        data.groupby("Region")
        .agg(
            loans=("Status", "size"),
            exposure=("loan_amount", "sum")
        )
        .reset_index()
        .sort_values("exposure", ascending=True)
    )

    fig = px.bar(
        region,
        x="exposure",
        y="Region",
        orientation="h",
        color="exposure",
        color_continuous_scale=["#24584E", "#38B89B"],
        title="Loan Exposure by Region",
        labels={
            "exposure": "Total loan exposure",
            "Region": "Region"
        }
    )

    fig.update_layout(coloraxis_showscale=False)

    st.plotly_chart(
        chart_style(fig),
        use_container_width=True
    )

if not purpose.empty:
    largest = purpose.sort_values("exposure", ascending=False).iloc[0]
    share = largest["exposure"] / exposure * 100 if exposure else 0

    insight(
        f"The largest loan-purpose segment is "
        f"<b>{largest['loan_purpose']}</b>, contributing "
        f"<b>{share:.1f}%</b> of total loan exposure in the current selection."
    )

# Status distribution
left, right = st.columns([1, 1.4])

with left:
    status_counts = (
        data["Status"].value_counts().sort_index()
        .rename_axis("Status")
        .reset_index(name="Loans")
    )

    fig = px.pie(
        status_counts,
        names="Status",
        values="Loans",
        hole=0.68,
        color="Status",
        color_discrete_map={0: BLUE, 1: ORANGE},
        title="Portfolio Distribution by Status"
    )

    fig.update_traces(
        textinfo="percent+label",
        textposition="inside"
    )

    st.plotly_chart(
        chart_style(fig, 330),
        use_container_width=True
    )

with right:
    st.markdown("### Portfolio Status Breakdown")

    for _, row in status_counts.iterrows():
        share = row["Loans"] / total * 100

        st.markdown(
            f"**Status {int(row['Status'])}**"
            f"<span style='float:right;color:#B9CADA'>"
            f"{int(row['Loans']):,} &nbsp; | &nbsp; {share:.2f}%"
            f"</span>",
            unsafe_allow_html=True
        )

        color = BLUE if row["Status"] == 0 else ORANGE

        st.markdown(
            f"""
            <div style="height:11px;background:#293B4E;
                        border-radius:10px;margin:8px 0 22px 0;">
                <div style="height:11px;width:{share}%;
                            background:{color};border-radius:10px;">
                </div>
            </div>
            """,
            unsafe_allow_html=True
        )

    st.markdown(
        "The status distribution shows the proportion of records in "
        "each target category. It is not a time-based trend."
    )

st.markdown('<div class="divider"></div>', unsafe_allow_html=True)


# =====================================================
# SECTION 2: SEGMENT PERFORMANCE
# =====================================================

section_heading(
    "02  Segment Performance",
    "Identify segments with higher observed Status 1 shares and compare them with the portfolio benchmark."
)

baseline = status1_pct

left, right = st.columns(2)

for container, dimension, title in [
    (left, "loan_purpose", "Status 1 Share by Loan Purpose"),
    (right, "Region", "Status 1 Share by Region")
]:
    with container:
        result = segment_table(data, dimension)

        fig = px.bar(
            result.sort_values("status1_share"),
            x="status1_share",
            y=dimension,
            orientation="h",
            color="status1_share",
            color_continuous_scale=["#286C9C", "#ECA14B"],
            title=title,
            labels={
                "status1_share": "Status 1 share (%)",
                dimension: dimension.replace("_", " ").title()
            }
        )

        fig.add_vline(
            x=baseline,
            line_dash="dash",
            line_color="#FFFFFF",
            annotation_text=f"Portfolio avg. {baseline:.1f}%",
            annotation_position="top"
        )

        fig.update_traces(
            texttemplate="%{x:.1f}%",
            textposition="outside"
        )

        fig.update_layout(coloraxis_showscale=False)

        st.plotly_chart(
            chart_style(fig),
            use_container_width=True
        )

st.markdown("### Segment Comparison")

dimension = st.selectbox(
    "Analyse a segment dimension",
    [
        "loan_purpose",
        "Region",
        "credit_score_band",
        "construction_type",
        "risk_category"
    ]
)

result = segment_table(data, dimension)

result["difference_pp"] = (
    result["status1_share"] - baseline
)

display = result.rename(columns={
    dimension: "Segment",
    "loans": "Loan Count",
    "status1_share": "Status 1 Share (%)",
    "exposure": "Total Exposure",
    "avg_loan": "Average Loan",
    "median_ltv": "Median LTV (%)",
    "portfolio_share": "Portfolio Share (%)",
    "difference_pp": "Difference vs Portfolio (pp)"
})

st.dataframe(
    display.round(2),
    use_container_width=True,
    hide_index=True,
    column_config={
        "Total Exposure": st.column_config.NumberColumn(
            format="%.0f"
        ),
        "Average Loan": st.column_config.NumberColumn(
            format="%.0f"
        )
    }
)

if not result.empty:
    top = result.iloc[0]

    insight(
        f"<b>Segment requiring further investigation:</b> "
        f"{top[dimension]} has the highest observed Status 1 share "
        f"among the displayed groups: <b>{top['status1_share']:.1f}%</b>. "
        f"The overall portfolio benchmark is {baseline:.1f}%. "
        f"The difference is descriptive and does not establish causation."
    )

st.markdown('<div class="divider"></div>', unsafe_allow_html=True)


# =====================================================
# SECTION 3: BORROWER FINANCIAL PROFILE
# =====================================================

section_heading(
    "03  Borrower Financial Profile",
    "Compare financial characteristics across the two observed Status categories."
)

left, right = st.columns(2)

with left:
    ltv = data.dropna(
        subset=["calculated_ltv_pct", "Status"]
    ).copy()

    if not ltv.empty:
        cap = ltv["calculated_ltv_pct"].quantile(0.99)
        ltv = ltv[ltv["calculated_ltv_pct"] <= cap]

        fig = px.box(
            ltv,
            x="Status",
            y="calculated_ltv_pct",
            color="Status",
            color_discrete_map={0: BLUE, 1: ORANGE},
            title="LTV Distribution by Status",
            labels={
                "Status": "Status category",
                "calculated_ltv_pct": "Calculated LTV (%)"
            },
            points=False
        )

        st.plotly_chart(
            chart_style(fig),
            use_container_width=True
        )

with right:
    income = data.dropna(
        subset=["income_clean", "Status"]
    ).copy()

    if not income.empty:
        cap = income["income_clean"].quantile(0.99)
        income = income[income["income_clean"] <= cap]

        fig = px.box(
            income,
            x="Status",
            y="income_clean",
            color="Status",
            color_discrete_map={0: BLUE, 1: ORANGE},
            title="Income Distribution by Status",
            labels={
                "Status": "Status category",
                "income_clean": "Borrower income"
            },
            points=False
        )

        st.plotly_chart(
            chart_style(fig),
            use_container_width=True
        )

# Group statistics
st.markdown("### Financial Profile Comparison")

financial = (
    data.groupby("Status")
    .agg(
        Loans=("Status", "size"),
        Average_LTV=("calculated_ltv_pct", "mean"),
        Median_LTV=("calculated_ltv_pct", "median"),
        Average_Income=("income_clean", "mean"),
        Median_Income=("income_clean", "median"),
        Average_Loan=("loan_amount", "mean")
    )
    .reset_index()
)

st.dataframe(
    financial.round(2),
    use_container_width=True,
    hide_index=True
)

st.markdown('<div class="divider"></div>', unsafe_allow_html=True)


# =====================================================
# SECTION 4: RISK SCREENING
# =====================================================

section_heading(
    "04  Risk Screening",
    "Explore the existing heuristic risk categories and their observed portfolio outcomes."
)

risk_data = segment_table(data, "risk_category")

left, right = st.columns(2)

with left:
    fig = px.bar(
        risk_data.sort_values("loans", ascending=True),
        x="loans",
        y="risk_category",
        orientation="h",
        color="risk_category",
        color_discrete_sequence=[
            GREEN, BLUE, ORANGE, RED, PURPLE
        ],
        title="Loan Count by Risk Category",
        labels={
            "loans": "Number of loans",
            "risk_category": "Risk category"
        }
    )

    fig.update_layout(showlegend=False)

    st.plotly_chart(
        chart_style(fig),
        use_container_width=True
    )

with right:
    fig = px.bar(
        risk_data.sort_values("status1_share"),
        x="status1_share",
        y="risk_category",
        orientation="h",
        color="status1_share",
        color_continuous_scale=["#2877A9", "#EAA14B"],
        title="Status 1 Share by Risk Category",
        labels={
            "status1_share": "Status 1 share (%)",
            "risk_category": "Risk category"
        }
    )

    fig.add_vline(
        x=baseline,
        line_dash="dash",
        line_color="white"
    )

    fig.update_traces(
        texttemplate="%{x:.1f}%",
        textposition="outside"
    )

    fig.update_layout(coloraxis_showscale=False)

    st.plotly_chart(
        chart_style(fig),
        use_container_width=True
    )

st.markdown("### Risk Category Summary")

risk_display = risk_data.rename(columns={
    "risk_category": "Risk Category",
    "loans": "Loan Count",
    "status1_share": "Status 1 Share (%)",
    "exposure": "Total Exposure",
    "avg_loan": "Average Loan",
    "median_ltv": "Median LTV (%)",
    "portfolio_share": "Portfolio Share (%)"
})

st.dataframe(
    risk_display.round(2),
    use_container_width=True,
    hide_index=True
)

insight(
    "Risk categories are heuristic screening segments, not validated "
    "default probabilities. A segment with a higher observed Status 1 "
    "share can be prioritized for further review, but this alone does "
    "not prove that the screening category predicts future defaults."
)


# =====================================================
# FOOTER
# =====================================================

st.markdown('<div class="divider"></div>', unsafe_allow_html=True)

left, right = st.columns([2, 1])

with left:
    st.markdown("### Export Portfolio Data")
    st.caption("Download the current filtered analysis dataset.")

with right:
    st.download_button(
        "Download CSV",
        data=data.to_csv(index=False).encode("utf-8"),
        file_name="credit_portfolio_analysis.csv",
        mime="text/csv",
        use_container_width=True
    )

st.markdown(
    """
    <div class="small-note">
    CREDITPULSE · LOAN PORTFOLIO ANALYTICS<br>
    Data source: Loan Default dataset · 2019<br>
    Status values are shown as supplied by the dataset.
    All comparisons are descriptive, not causal.
    </div>
    """,
    unsafe_allow_html=True
)
