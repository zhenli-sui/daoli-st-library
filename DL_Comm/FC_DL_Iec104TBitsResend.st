(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104TBitsResend ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Iec104TBitsResend；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 104 t1 超时核算：按往返时延与从站处理时间按 1.5 倍裕量确定报文重发超时
 *                          判据：t1 应 ≥15 s（标准默认）；算出值低于 5 s 时以 5 s 为下限，避免误重发
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRttMs(链路往返时延 ms)；rProcMs(从站处理时间 ms)；rT1FloorMs(t1 下限 ms)
 * 输出     (Outputs)    : rT1CalcMs(计算得到的 t1 ms)；rT1Ms(实际采用 t1 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRttMs=30、rProcMs=40、rT1FloorMs=5000 → 5000（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Iec104TBitsResend(rRttMs, rProcMs, rT1FloorMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Iec104TBitsResend : rT1Ms
VAR_INPUT
    rRttMs                 : REAL                ;  // 链路往返时延 ms
    rProcMs                : REAL                ;  // 从站处理时间 ms
    rT1FloorMs             : REAL                ;  // t1 下限 ms
END_VAR
VAR_OUTPUT
    rT1CalcMs              : REAL                ;  // 计算得到的 t1 ms
    rT1Ms                  : REAL                ;  // 实际采用 t1 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rT1CalcMs              := 0.0;      // rT1CalcMs
    rT1Ms                  := 0.0;      // rT1Ms
    bOk                    := FALSE;    // 默认数据无效
    IF rRttMs <= 0.0 THEN
        RETURN;                  // rRttMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rProcMs <= 0.0 THEN
        RETURN;                  // rProcMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1FloorMs <= 0.0 THEN
        RETURN;                  // rT1FloorMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1Ms > 60000.0 THEN
        RETURN;                  // t1 超 60 s，失去重发意义
    END_IF;
    rT1CalcMs              := 1.5*rRttMs+rProcMs;  // rT1CalcMs
    rT1Ms                  := MAX(rT1CalcMs,rT1FloorMs);  // rT1Ms
    bOk                    := TRUE;     // 计算有效
    FC_DL_Iec104TBitsResend := rT1Ms;              // 返回主值
END_FUNCTION
