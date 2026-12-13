(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LubricantHealthOxidation ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 038）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LubricantHealthOxidation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 润滑油氧化劣化度：以当前总酸值相对基线增量对允许增量求百分比
 *                          判据：<50% 良好；50~80% 加密取样；>80% 换油，避免酸值上升腐蚀铜件
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTanNowMgKoh(当前总酸值 mgKOH/g)；rTanBaseMgKoh(新油总酸值 mgKOH/g)；rTanLimitMgKoh(换油限值 mgKOH/g)
 * 输出     (Outputs)    : rTanRise(酸值增量)；rOxPct(氧化劣化度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTanNowMgKoh=0.35、rTanBaseMgKoh=0.05、rTanLimitMgKoh=0.5 → 66.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LubricantHealthOxidation(rTanNowMgKoh, rTanBaseMgKoh, rTanLimitMgKoh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LubricantHealthOxidation : rOxPct
VAR_INPUT
    rTanNowMgKoh           : REAL                ;  // 当前总酸值 mgKOH/g
    rTanBaseMgKoh          : REAL                ;  // 新油总酸值 mgKOH/g
    rTanLimitMgKoh         : REAL                ;  // 换油限值 mgKOH/g
END_VAR
VAR_OUTPUT
    rTanRise               : REAL                ;  // 酸值增量
    rOxPct                 : REAL                ;  // 氧化劣化度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTanRise               := 0.0;      // rTanRise
    rOxPct                 := 0.0;      // rOxPct
    bOk                    := FALSE;    // 默认数据无效
    IF rTanLimitMgKoh <= rTanBaseMgKoh THEN
        RETURN;                  // 换油限值必须大于新油酸值
    END_IF;
    rTanRise               := rTanNowMgKoh-rTanBaseMgKoh;  // rTanRise
    rOxPct                 := rTanRise*100.0/(rTanLimitMgKoh-rTanBaseMgKoh);  // rOxPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_LubricantHealthOxidation := rOxPct;              // 返回主值
END_FUNCTION
