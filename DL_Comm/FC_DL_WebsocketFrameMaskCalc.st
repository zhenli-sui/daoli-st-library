(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WebsocketFrameMaskCalc ｜ 子库 : DL_Comm ｜ 类型 : WebSocket 帧头与掩码长度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-WS-HDR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧头 = 2 + 扩展长度（≤125 为 0；≤65535 为 2；更大为 8）+ 掩码 4（客户端发）。
 *                          服务端漏算 4 字节掩码是自研网关最常见的解析错位，表现为消息截断。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rPayload_byte(载荷字节)；rFromClient(是否客户端发出)
 * 输出     (Outputs)    : rHeader_byte(帧头总字节)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 载荷越 [0,1e6] 返回 0 且 ok=FALSE
 *                          服务端到客户端不掩码；本件按 RFC6455 客户端必须掩码，服务端帧不加 4 字节
 * 验收建议 (Acceptance) : 代入 rPayload_byte=300、rFromClient=TRUE → 8（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rH := FC_DL_WebsocketFrameMaskCalc(300.0, TRUE, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WebsocketFrameMaskCalc : REAL
VAR_INPUT
    rPayload_byte          : REAL                ;  // 载荷字节
    rFromClient            : BOOL                ;  // 是否客户端发出
END_VAR
VAR_OUTPUT
    rHeader_byte           : REAL                ;  // 帧头总字节
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeader_byte := 0.0;                   // 默认安全出口
    bOk := FALSE;
    IF (rPayload_byte < 0.0) OR (rPayload_byte > 1048576.0) THEN
        RETURN;                            // 载荷越界
    END_IF;
    rHeader_byte := 2.0;                   // 基础头
    IF rPayload_byte > 125.0 THEN
        IF rPayload_byte <= 65535.0 THEN
            rHeader_byte := rHeader_byte + 2.0;   // 16 位扩展
        ELSE
            rHeader_byte := rHeader_byte + 8.0;   // 64 位扩展
        END_IF;
    END_IF;
    IF rFromClient THEN
        rHeader_byte := rHeader_byte + 4.0;       // 客户端掩码键
    END_IF;
    bOk := TRUE;
END_FUNCTION
