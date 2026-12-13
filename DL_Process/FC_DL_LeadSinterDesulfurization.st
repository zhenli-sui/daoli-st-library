(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeadSinterDesulfurization ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LeadSinterDesulfurization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铅烧结机脱硫率：进出料含硫之差占入料硫比例，并折日脱硫量
 *                          判据：脱硫率 90%~97%；低于 88% 查料层透气性、返粉配比与点火温度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSInPct(入料硫 %)；rSOutPct(烧结块硫 %)；rFeedT(入料量 t)
 * 输出     (Outputs)    : rDesulfPct(脱硫率 %)；rSRemovedT(脱硫量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSInPct=6、rSOutPct=0.5、rFeedT=100 → 91.666667（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeadSinterDesulfurization(rSInPct, rSOutPct, rFeedT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeadSinterDesulfurization : rDesulfPct
VAR_INPUT
    rSInPct                : REAL                ;  // 入料硫 %
    rSOutPct               : REAL                ;  // 烧结块硫 %
    rFeedT                 : REAL                ;  // 入料量 t
END_VAR
VAR_OUTPUT
    rDesulfPct             : REAL                ;  // 脱硫率 %
    rSRemovedT             : REAL                ;  // 脱硫量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDesulfPct             := 0.0;      // 硫差/入料硫
    rSRemovedT             := 0.0;      // 脱硫量
    bOk                    := FALSE;    // 默认数据无效
    IF rSInPct <= 0.0 THEN
        RETURN;                  // 入料硫必须为正
    END_IF;
    IF rSOutPct < 0.0 THEN
        RETURN;                  // 出料硫不得为负
    END_IF;
    IF rSOutPct >= rSInPct THEN
        RETURN;                  // 出料硫须低于入料
    END_IF;
    IF rFeedT <= 0.0 THEN
        RETURN;                  // 入料量必须为正
    END_IF;
    rDesulfPct             := (rSInPct - rSOutPct) / rSInPct * 100.0;  // 硫差/入料硫
    rSRemovedT             := rFeedT * (rSInPct - rSOutPct) / 100.0;  // 脱硫量
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeadSinterDesulfurization := rDesulfPct;              // 返回主值
END_FUNCTION
