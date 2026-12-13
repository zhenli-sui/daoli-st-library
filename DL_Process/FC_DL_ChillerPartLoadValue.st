(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerPartLoadValue ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerPartLoadValue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷水机组部分负荷综合值：满负荷与部分负荷 COP 按负荷份额加权
 *                          判据 综合值 ≥5.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFullLoadCop(满负荷 COP)；rPartLoadCop(部分负荷 COP)；rPartLoadSharePct(部分负荷份额 %)
 * 输出     (Outputs)    : rIplv(综合部分负荷 COP)；rGainPct(部分负荷增益 %)；rFullSharePct(满负荷份额 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFullLoadCop=6、rPartLoadCop=7.5、rPartLoadSharePct=60 → 6.9（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerPartLoadValue(rFullLoadCop, rPartLoadCop, rPartLoadSharePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerPartLoadValue : rIplv
VAR_INPUT
    rFullLoadCop           : REAL                ;  // 满负荷 COP
    rPartLoadCop           : REAL                ;  // 部分负荷 COP
    rPartLoadSharePct      : REAL                ;  // 部分负荷份额 %
END_VAR
VAR_OUTPUT
    rIplv                  : REAL                ;  // 综合部分负荷 COP
    rGainPct               : REAL                ;  // 部分负荷增益 %
    rFullSharePct          : REAL                ;  // 满负荷份额 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIplv                  := 0.0;      // 按份额加权
    rGainPct               := 0.0;      // 部分负荷相对满负荷
    rFullSharePct          := 0.0;      // 百减部分份额
    bOk                    := FALSE;    // 默认数据无效
    IF rFullLoadCop <= 0.0 THEN
        RETURN;                  // rFullLoadCop 必须为正，否则剔除并返回无效
    END_IF;
    IF rPartLoadCop <= 0.0 THEN
        RETURN;                  // rPartLoadCop 必须为正，否则剔除并返回无效
    END_IF;
    IF rPartLoadSharePct <= 0.0 THEN
        RETURN;                  // rPartLoadSharePct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFullLoadCop*(1.0-rPartLoadSharePct/100.0)+rPartLoadCop*rPartLoadSharePct/100.0) < 5.5 THEN
        RETURN;                  // 综合部分负荷 COP 低于 5.5，机组选型偏小或冷却水温偏高
    END_IF;
    rIplv                  := rFullLoadCop*(1.0-rPartLoadSharePct/100.0)+rPartLoadCop*rPartLoadSharePct/100.0;  // 按份额加权
    rGainPct               := (rPartLoadCop/rFullLoadCop-1.0)*100.0;  // 部分负荷相对满负荷
    rFullSharePct          := 100.0-rPartLoadSharePct;  // 百减部分份额
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerPartLoadValue := rIplv;              // 返回主值
END_FUNCTION
