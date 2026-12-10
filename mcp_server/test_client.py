import asyncio, sys
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client


async def main():
    params = StdioServerParameters(command=sys.executable, args=["mcp_server/server.py"])
    async with stdio_client(params) as (r, w):
        async with ClientSession(r, w) as s:
            await s.initialize()
            print([t.name for t in (await s.list_tools()).tools])
            print((await s.call_tool("get_portfolio_kpis", {})).content[0].text)
            print((await s.call_tool("get_customer_360", {"customer_id": "C0004"})).content[0].text[:400])

asyncio.run(main())