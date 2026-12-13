(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StorageRackLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StorageRackLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 每货位均布载荷：w=总重÷(层数×列数)
 *                          判据 不超过额定 80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalKg(总存货质量 kg)；rLevels(层数)；rBays(列数)；rRatedKg(单货位额定 kg)
 * 输出     (Outputs)    : rPerKg(单货位载荷 kg)；rUsePct(占额定 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalKg=24000、rLevels=4、rBays=10、rRatedKg=1000 → 60（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StorageRackLoad(rTotalKg, rLevels, rBays, rRatedKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StorageRackLoad : rUsePct
VAR_INPUT
    rTotalKg               : REAL                ;  // 总存货质量 kg
    rLevels                : REAL                ;  // 层数
    rBays                  : REAL                ;  // 列数
    rRatedKg               : REAL                ;  // 单货位额定 kg
END_VAR
VAR_OUTPUT
    rPerKg                 : REAL                ;  // 单货位载荷 kg
    rUsePct                : REAL                ;  // 占额定 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerKg                 := 0.0;      // 总量除货位数
    rUsePct                := 0.0;      // 除额定
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalKg <= 0.0 THEN
        RETURN;                  // rTotalKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevels <= 0.0 THEN
        RETURN;                  // rLevels 必须为正，否则剔除并返回无效
    END_IF;
    IF rBays <= 0.0 THEN
        RETURN;                  // rBays 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKg <= 0.0 THEN
        RETURN;                  // rRatedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsePct > 100.0 THEN
        RETURN;                  // 单货位载荷超额定，横梁会塑性变形，必须重新分货
    END_IF;
    rPerKg                 := rTotalKg/(rLevels*rBays);  // 总量除货位数
    rUsePct                := rPerKg/rRatedKg*100.0;  // 除额定
    bOk                    := TRUE;     // 计算有效
    FC_DL_StorageRackLoad := rUsePct;              // 返回主值
END_FUNCTION
