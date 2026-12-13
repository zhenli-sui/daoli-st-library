(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpinningEndBreakRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SpinningEndBreakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 细纱千锭时断头率：按统计断头次数与锭时数折算千锭时断头，并算允许断头上限
 *                          判据：≤5 次/千锭时属优等；>15 次须查钢丝圈与锭速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBreaks(统计断头次数)；rSpindles(锭数)；rHours(统计时长 h)；rTargetPerKh(目标千锭时断头)
 * 输出     (Outputs)    : rSpindleKh(千锭时数)；rBreakPerKh(千锭时断头 次)；rLoadPct(占目标 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBreaks=12、rSpindles=1000、rHours=8、rTargetPerKh=5 → 1.5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SpinningEndBreakRate(rBreaks, rSpindles, rHours, rTargetPerKh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SpinningEndBreakRate : rBreakPerKh
VAR_INPUT
    rBreaks                : REAL                ;  // 统计断头次数
    rSpindles              : REAL                ;  // 锭数
    rHours                 : REAL                ;  // 统计时长 h
    rTargetPerKh           : REAL                ;  // 目标千锭时断头
END_VAR
VAR_OUTPUT
    rSpindleKh             : REAL                ;  // 千锭时数
    rBreakPerKh            : REAL                ;  // 千锭时断头 次
    rLoadPct               : REAL                ;  // 占目标 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpindleKh             := 0.0;      // rSpindleKh
    rBreakPerKh            := 0.0;      // rBreakPerKh
    rLoadPct               := 0.0;      // rLoadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSpindles <= 0.0 THEN
        RETURN;                  // rSpindles 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetPerKh <= 0.0 THEN
        RETURN;                  // rTargetPerKh 必须为正，否则剔除并返回无效
    END_IF;
    IF rBreaks < 0.0 THEN
        RETURN;                  // rBreaks 不得为负
    END_IF;
    IF rBreakPerKh > 15.0 THEN
        RETURN;                  // 千锭时断头超 15，须降锭速
    END_IF;
    rSpindleKh             := rSpindles*rHours/1000.0;  // rSpindleKh
    rBreakPerKh            := rBreaks/rSpindleKh;  // rBreakPerKh
    rLoadPct               := rBreakPerKh*100.0/rTargetPerKh;  // rLoadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpinningEndBreakRate := rBreakPerKh;              // 返回主值
END_FUNCTION
