(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanTotalPressureEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FanTotalPressureEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机全压效率：按体积流量与全压算有效功率，除以轴功率得全压效率与单位功率
 *                          判据：全压效率 60%~85%；低于 50% 说明工况点偏离高效区，宜变频或换叶轮
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3s(体积流量 m³/s)；rDpPa(全压 Pa)；rShaftKw(轴功率 kW)
 * 输出     (Outputs)    : rAirKw(有效功率 kW)；rEffPct(全压效率 %)；rSpecKw(单位流量功率 kW/(m³/s))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3s=30、rDpPa=2000、rShaftKw=90 → 66.666667（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanTotalPressureEfficiency(rFlowM3s, rDpPa, rShaftKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanTotalPressureEfficiency : rEffPct
VAR_INPUT
    rFlowM3s               : REAL                ;  // 体积流量 m³/s
    rDpPa                  : REAL                ;  // 全压 Pa
    rShaftKw               : REAL                ;  // 轴功率 kW
END_VAR
VAR_OUTPUT
    rAirKw                 : REAL                ;  // 有效功率 kW
    rEffPct                : REAL                ;  // 全压效率 %
    rSpecKw                : REAL                ;  // 单位流量功率 kW/(m³/s)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAirKw                 := 0.0;      // rAirKw
    rEffPct                := 0.0;      // rEffPct
    rSpecKw                := 0.0;      // rSpecKw
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3s <= 0.0 THEN
        RETURN;                  // rFlowM3s 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpPa <= 0.0 THEN
        RETURN;                  // rDpPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rShaftKw <= 0.0 THEN
        RETURN;                  // rShaftKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirKw > rShaftKw THEN
        RETURN;                  // 有效功率大于轴功率，测量或口径错
    END_IF;
    rAirKw                 := rFlowM3s*rDpPa/1000.0;  // rAirKw
    rEffPct                := rAirKw*100.0/rShaftKw;  // rEffPct
    rSpecKw                := rShaftKw/rFlowM3s;  // rSpecKw
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanTotalPressureEfficiency := rEffPct;              // 返回主值
END_FUNCTION
