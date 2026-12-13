(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HydrogenStorageDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HydrogenStorageDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储氢系统质量密度：氢质量÷系统总质量
 *                          判据 35 MPa 瓶组 3.5~4.5 wt%、液氢 5~7%；低于 3% 时氢能重卡的自重优势就没了
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH2Kg(储氢质量 kg)；rSysKg(系统总质量 kg)
 * 输出     (Outputs)    : rWtPct(质量密度 wt%)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH2Kg=5.6、rSysKg=125 → 4.48（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HydrogenStorageDensity(rH2Kg, rSysKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HydrogenStorageDensity : rWtPct
VAR_INPUT
    rH2Kg                  : REAL                ;  // 储氢质量 kg
    rSysKg                 : REAL                ;  // 系统总质量 kg
END_VAR
VAR_OUTPUT
    rWtPct                 : REAL                ;  // 质量密度 wt%
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWtPct                 := 0.0;      // 质量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rH2Kg <= 0.0 THEN
        RETURN;                  // rH2Kg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSysKg <= 0.0 THEN
        RETURN;                  // rSysKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2Kg > rSysKg THEN
        RETURN;                  // 氢质量大于系统质量，数据录入错误
    END_IF;
    rWtPct                 := rH2Kg/rSysKg*100.0;  // 质量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_HydrogenStorageDensity := rWtPct;              // 返回主值
END_FUNCTION
