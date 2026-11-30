using System;
using System.Collections.Generic;
using System.Text;
using Newtonsoft.Json;

namespace APIVerve.API.PurchasingPower
{
    /// <summary>
    /// Query options for the Purchasing Power API
    /// </summary>
    public class PurchasingPowerQueryOptions
    {
        /// <summary>
        /// The dollar amount to convert (0 to 1,000,000,000,000)
        /// </summary>
        [JsonProperty("amount")]
        public double Amount { get; set; }

        /// <summary>
        /// Starting period: a year (YYYY, priced at January of that year) or a month (YYYY-MM). Data available from 1913-01
        /// </summary>
        [JsonProperty("from")]
        public string From { get; set; }

        /// <summary>
        /// Ending period: a year (YYYY, priced at January) or a month (YYYY-MM). Omit for the latest published month
        /// </summary>
        [JsonProperty("to")]
        public string To { get; set; }
    }
}
