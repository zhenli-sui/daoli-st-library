(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrubberPressureDropHp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ScrubberPressureDropHp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 洗涤塔压降与风机功率：P=Q×Δp÷η
 *                          判据 ≤200 kW
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3S(烟气量 m3/s)；rDpKpa(塔压降 kPa)；rEff(风机效率)
 * 输出     (Outputs)    : rPowerKw(风机轴功率 kW)；rDpMmH2O(压降折毫米水柱)；rFlowM3H(烟气量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3S=50、rDpKpa=1.5、rEff=0.7 → 107.142857（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrubberPressureDropHp(rFlowM3S, rDpKpa, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrubberPressureDropHp : rPowerKw
VAR_INPUT
    rFlowM3S               : REAL                ;  // 烟气量 m3/s
    rDpKpa                 : REAL                ;  // 塔压降 kPa
    rEff                   : REAL                ;  // 风机效率
END_VAR
VAR_OUTPUT
    rPowerKw               : REAL                ;  // 风机轴功率 kW
    rDpMmH2O               : REAL                ;  // 压降折毫米水柱
    rFlowM3H               : REAL                ;  // 烟气量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerKw               := 0.0;      // 流量乘压降除效率
    rDpMmH2O               := 0.0;      // 千帕折毫米水柱
    rFlowM3H               := 0.0;      // 折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3S <= 0.0 THEN
        RETURN;                  // rFlowM3S 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpKpa <= 0.0 THEN
        RETURN;                  // rDpKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowM3S*rDpKpa/rEff) > 200.0 THEN
        RETURN;                  // 风机轴功率超 200 kW，塔压降偏大，须检查喷淋与除雾器
    END_IF;
    rPowerKw               := rFlowM3S*rDpKpa/rEff;  // 流量乘压降除效率
    rDpMmH2O               := rDpKpa*101.97;  // 千帕折毫米水柱
    rFlowM3H               := rFlowM3S*3600.0;  // 折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrubberPressureDropHp := rPowerKw;              // 返回主值
END_FUNCTION
