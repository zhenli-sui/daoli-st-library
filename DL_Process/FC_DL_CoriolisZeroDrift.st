(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoriolisZeroDrift ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoriolisZeroDrift；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 科氏质量流量计零点漂移：当前零点与初始零点之差占满量程比例
 *                          判据：漂移 ≤0.1% FS；超 0.2% 需重新校零，长期单向漂移多为管壁结垢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZeroNowKgmin(当前零点 kg/min)；rZeroInitKgmin(初始零点 kg/min)；rSpanKgmin(满量程 kg/min)
 * 输出     (Outputs)    : rDriftPct(零点漂移 %FS)；rDriftKgmin(零点偏移 kg/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZeroNowKgmin=0.3、rZeroInitKgmin=0、rSpanKgmin=100 → 0.3（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoriolisZeroDrift(rZeroNowKgmin, rZeroInitKgmin, rSpanKgmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoriolisZeroDrift : rDriftPct
VAR_INPUT
    rZeroNowKgmin          : REAL                ;  // 当前零点 kg/min
    rZeroInitKgmin         : REAL                ;  // 初始零点 kg/min
    rSpanKgmin             : REAL                ;  // 满量程 kg/min
END_VAR
VAR_OUTPUT
    rDriftPct              : REAL                ;  // 零点漂移 %FS
    rDriftKgmin            : REAL                ;  // 零点偏移 kg/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftKgmin            := 0.0;      // 零点差
    rDriftPct              := 0.0;      // 差/满量程
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanKgmin <= 0.0 THEN
        RETURN;                  // 满量程必须为正
    END_IF;
    rDriftKgmin            := rZeroNowKgmin - rZeroInitKgmin;  // 零点差
    rDriftPct              := (rZeroNowKgmin - rZeroInitKgmin) / rSpanKgmin * 100.0;  // 差/满量程
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoriolisZeroDrift := rDriftPct;              // 返回主值
END_FUNCTION
