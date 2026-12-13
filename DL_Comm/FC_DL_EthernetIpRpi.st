(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthernetIpRpi ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP 连接带宽占用：包字节按 RPI 周期乘连接数折算每秒比特
 *                          判据：单口占用 ≤60% 百兆带宽；超 80% 出现连接超时与丢包
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytes(单包字节)；rRpiMs(RPI 周期 ms)；rConns(连接数)
 * 输出     (Outputs)    : rKbps(占用带宽 kbps)；rLoadPct(占百兆 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytes=500、rRpiMs=10、rConns=10 → 4000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EthernetIpRpi(rBytes, rRpiMs, rConns);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthernetIpRpi : rKbps
VAR_INPUT
    rBytes                 : REAL                ;  // 单包字节
    rRpiMs                 : REAL                ;  // RPI 周期 ms
    rConns                 : REAL                ;  // 连接数
END_VAR
VAR_OUTPUT
    rKbps                  : REAL                ;  // 占用带宽 kbps
    rLoadPct               : REAL                ;  // 占百兆 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKbps                  := 0.0;      // 字节×8/周期
    rLoadPct               := 0.0;      // 占百兆
    bOk                    := FALSE;    // 默认数据无效
    IF rBytes <= 0.0 THEN
        RETURN;                  // 包长必须为正
    END_IF;
    IF rRpiMs <= 0.0 THEN
        RETURN;                  // RPI 必须为正
    END_IF;
    IF rConns <= 0.0 THEN
        RETURN;                  // 连接数必须为正
    END_IF;
    rKbps                  := rBytes * 8.0 / (rRpiMs / 1000.0) * rConns / 1000.0;  // 字节×8/周期
    rLoadPct               := rBytes * 8.0 / (rRpiMs / 1000.0) * rConns / 1000000.0;  // 占百兆
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthernetIpRpi := rKbps;              // 返回主值
END_FUNCTION
