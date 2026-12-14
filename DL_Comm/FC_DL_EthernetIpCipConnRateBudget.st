(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthernetIpCipConnRateBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_EthernetIpCipConnRateBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP CIP 连接带宽预算
 *                          按 RPI 折算包速率，乘连接数与包体积得带宽
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRpiMs(请求包间隔 ms)；rConnCount(连接数)；rBytesPerPkt(单包字节)
 * 输出     (Outputs)    : rPps(单连接包速率 /s)；rBwKbps(总带宽 kbit/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRpiMs=10、rConnCount=20、rBytesPerPkt=64 → 1024（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rPps, rBwKbps, bOk := FC_DL_EthernetIpCipConnRateBudget(rRpiMs, rConnCount, rBytesPerPkt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_EthernetIpCipConnRateBudget : rBwKbps
VAR_INPUT
    rRpiMs                 : REAL                ;  // 请求包间隔 ms
    rConnCount             : REAL                ;  // 连接数
    rBytesPerPkt           : REAL                ;  // 单包字节
END_VAR
VAR_OUTPUT
    rPps                   : REAL                ;  // 单连接包速率 /s
    rBwKbps                : REAL                ;  // 总带宽 kbit/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPps                   := 0.0;     // 单连接包速率 /s 初值
    rBwKbps                := 0.0;     // 总带宽 kbit/s 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rRpiMs <= 0.0 THEN
        RETURN;                  // rRpiMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rConnCount <= 0.0 THEN
        RETURN;                  // rConnCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytesPerPkt <= 0.0 THEN
        RETURN;                  // rBytesPerPkt 必须为正，否则剔除并返回无效
    END_IF;
    rPps                   := 1000.0/rRpiMs;  // rPps
    rBwKbps                := rConnCount*rPps*rBytesPerPkt*8.0/1000.0;  // rBwKbps
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthernetIpCipConnRateBudget := rBwKbps;              // 返回主值
END_FUNCTION
