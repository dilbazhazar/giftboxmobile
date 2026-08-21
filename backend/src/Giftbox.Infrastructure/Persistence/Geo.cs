using NetTopologySuite.Geometries;

namespace Giftbox.Infrastructure.Persistence;

public static class Geo
{
    /// <summary>
    /// WGS84 point. Longitude first: that is the order PostGIS expects, and
    /// swapping them is the classic way to end up in the Gulf of Guinea.
    /// </summary>
    public static Point Point(double latitude, double longitude) =>
        new(longitude, latitude) { SRID = 4326 };
}
