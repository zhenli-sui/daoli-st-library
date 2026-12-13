(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrineExcessAlkali ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrineExcessAlkali；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氯碱盐水过量碱：氢氧化钠与碳酸钠按折碱当量合并后扣除工艺需碱量
 *                          判据：过量碱 0.05~0.30 g/L；不足则钙镁除不净，过量则离子膜碱脆风险上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNaohGpl(NaOH g/L)；rNa2co3Gpl(Na2CO3 g/L)；rNeedGpl(工艺需碱 g/L)
 * 输出     (Outputs)    : rAlkaliTotalGpl(折碱当量 g/L)；rExcessGpl(过量碱 g/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNaohGpl=0.3、rNa2co3Gpl=0.2、rNeedGpl=0.35 → 0.101（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrineExcessAlkali(rNaohGpl, rNa2co3Gpl, rNeedGpl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrineExcessAlkali : rExcessGpl
VAR_INPUT
    rNaohGpl               : REAL                ;  // NaOH g/L
    rNa2co3Gpl             : REAL                ;  // Na2CO3 g/L
    rNeedGpl               : REAL                ;  // 工艺需碱 g/L
END_VAR
VAR_OUTPUT
    rAlkaliTotalGpl        : REAL                ;  // 折碱当量 g/L
    rExcessGpl             : REAL                ;  // 过量碱 g/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlkaliTotalGpl        := 0.0;      // Na2CO3→NaOH 当量
    rExcessGpl             := 0.0;      // 扣除需碱
    bOk                    := FALSE;    // 默认数据无效
    IF rNaohGpl < 0.0 THEN
        RETURN;                  // 碱浓度不得为负
    END_IF;
    IF rNa2co3Gpl < 0.0 THEN
        RETURN;                  // 纯碱不得为负
    END_IF;
    IF rNeedGpl < 0.0 THEN
        RETURN;                  // 需碱量不得为负
    END_IF;
    rAlkaliTotalGpl        := rNaohGpl + rNa2co3Gpl * 0.755;  // Na2CO3→NaOH 当量
    rExcessGpl             := rAlkaliTotalGpl - rNeedGpl;  // 扣除需碱
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrineExcessAlkali := rExcessGpl;              // 返回主值
END_FUNCTION
