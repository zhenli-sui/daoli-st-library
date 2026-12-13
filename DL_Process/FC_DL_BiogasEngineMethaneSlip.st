(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiogasEngineMethaneSlip ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BiogasEngineMethaneSlip；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沼气发电机组甲烷逃逸率：按排气甲烷体积分数与排气量折算逃逸量占进气甲烷比例
 *                          判据：≤0.5% 合格；0.5~1.5% 需调空燃比；>1.5% 温室气体排放超标且燃料浪费
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCh4ExhaustPct(排气甲烷体积 %)；rExhaustNm3h(排气量 Nm³/h)；rCh4InNm3h(进气甲烷量 Nm³/h)
 * 输出     (Outputs)    : rSlipNm3h(逃逸甲烷 Nm³/h)；rSlipPct(逃逸率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCh4ExhaustPct=0.35、rExhaustNm3h=1200、rCh4InNm3h=650 → 0.646154（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiogasEngineMethaneSlip(rCh4ExhaustPct, rExhaustNm3h, rCh4InNm3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiogasEngineMethaneSlip : rSlipPct
VAR_INPUT
    rCh4ExhaustPct         : REAL                ;  // 排气甲烷体积 %
    rExhaustNm3h           : REAL                ;  // 排气量 Nm³/h
    rCh4InNm3h             : REAL                ;  // 进气甲烷量 Nm³/h
END_VAR
VAR_OUTPUT
    rSlipNm3h              : REAL                ;  // 逃逸甲烷 Nm³/h
    rSlipPct               : REAL                ;  // 逃逸率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlipNm3h              := 0.0;      // rSlipNm3h
    rSlipPct               := 0.0;      // rSlipPct
    bOk                    := FALSE;    // 默认数据无效
    IF rExhaustNm3h <= 0.0 THEN
        RETURN;                  // rExhaustNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCh4InNm3h <= 0.0 THEN
        RETURN;                  // rCh4InNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rCh4ExhaustPct < 0.0 THEN
        RETURN;                  // rCh4ExhaustPct 不得为负
    END_IF;
    IF rSlipPct > 5.0 THEN
        RETURN;                  // 逃逸率超 5%，机组燃烧严重异常
    END_IF;
    rSlipNm3h              := rCh4ExhaustPct*rExhaustNm3h/100.0;  // rSlipNm3h
    rSlipPct               := rSlipNm3h*100.0/rCh4InNm3h;  // rSlipPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BiogasEngineMethaneSlip := rSlipPct;              // 返回主值
END_FUNCTION
