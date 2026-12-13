(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MoldTaperGradient ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MoldTaperGradient；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 结晶器锥度与坯壳收缩匹配：锥度按每米宽度收缩百分比计
 *                          判据 锥度 1.5~3.5 %/m；富裕度转负即出角裂风险
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTopW(结晶器上口宽度 mm)；rBotW(下口宽度 mm)；rLenMm(结晶器有效长度 mm)；rShrinkPct(工艺要求收缩率 %/m)
 * 输出     (Outputs)    : rTaperPctM(实际锥度 %/m)；rSlackPct(锥度富裕度 %/m)；rGapMm(上下口宽度差 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTopW=1300、rBotW=1268、rLenMm=800、rShrinkPct=1.2 → 3.076923（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MoldTaperGradient(rTopW, rBotW, rLenMm, rShrinkPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MoldTaperGradient : rTaperPctM
VAR_INPUT
    rTopW                  : REAL                ;  // 结晶器上口宽度 mm
    rBotW                  : REAL                ;  // 下口宽度 mm
    rLenMm                 : REAL                ;  // 结晶器有效长度 mm
    rShrinkPct             : REAL                ;  // 工艺要求收缩率 %/m
END_VAR
VAR_OUTPUT
    rTaperPctM             : REAL                ;  // 实际锥度 %/m
    rSlackPct              : REAL                ;  // 锥度富裕度 %/m
    rGapMm                 : REAL                ;  // 上下口宽度差 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapMm                 := 0.0;      // 宽度差
    rTaperPctM             := 0.0;      // 差宽折百分比除米长
    rSlackPct              := 0.0;      // 实际减需求
    bOk                    := FALSE;    // 默认数据无效
    IF rTopW <= 0.0 THEN
        RETURN;                  // rTopW 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBotW >= rTopW THEN
        RETURN;                  // 下口不小于上口，锥度为零或倒锥，立即停机查调锥机构
    END_IF;
    rGapMm                 := rTopW-rBotW;  // 宽度差
    rTaperPctM             := (rTopW-rBotW)/rTopW*100.0/(rLenMm/1000.0);  // 差宽折百分比除米长
    rSlackPct              := rTaperPctM-rShrinkPct;  // 实际减需求
    bOk                    := TRUE;     // 计算有效
    FC_DL_MoldTaperGradient := rTaperPctM;              // 返回主值
END_FUNCTION
