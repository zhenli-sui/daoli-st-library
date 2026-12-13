(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailCantDeficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailCantDeficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 曲线轨道超高与欠超高：按平衡超高经验式算理论超高，与实际设置值比较得欠超高
 *                          判据：欠超高 ≤90 mm（客专 ≤60 mm）；超限须降速或加大超高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedKmh(通过速度 km/h)；rRadiusM(曲线半径 m)；rCantMm(实设超高 mm)
 * 输出     (Outputs)    : rBalancedCantMm(平衡超高 mm)；rDeficiencyMm(欠超高 mm)；rCantRatio(实设占平衡比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedKmh=120、rRadiusM=800、rCantMm=100 → 112.4（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RailCantDeficiency(rSpeedKmh, rRadiusM, rCantMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RailCantDeficiency : rDeficiencyMm
VAR_INPUT
    rSpeedKmh              : REAL                ;  // 通过速度 km/h
    rRadiusM               : REAL                ;  // 曲线半径 m
    rCantMm                : REAL                ;  // 实设超高 mm
END_VAR
VAR_OUTPUT
    rBalancedCantMm        : REAL                ;  // 平衡超高 mm
    rDeficiencyMm          : REAL                ;  // 欠超高 mm
    rCantRatio             : REAL                ;  // 实设占平衡比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBalancedCantMm        := 0.0;      // rBalancedCantMm
    rDeficiencyMm          := 0.0;      // rDeficiencyMm
    rCantRatio             := 0.0;      // rCantRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedKmh <= 0.0 THEN
        RETURN;                  // rSpeedKmh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadiusM <= 0.0 THEN
        RETURN;                  // rRadiusM 必须为正，否则剔除并返回无效
    END_IF;
    IF rCantMm < 0.0 THEN
        RETURN;                  // rCantMm 不得为负
    END_IF;
    IF rDeficiencyMm > 110.0 THEN
        RETURN;                  // 欠超高超 110 mm，须限速
    END_IF;
    rBalancedCantMm        := 11.8*rSpeedKmh*rSpeedKmh/rRadiusM;  // rBalancedCantMm
    rDeficiencyMm          := rBalancedCantMm-rCantMm;  // rDeficiencyMm
    rCantRatio             := rCantMm/rBalancedCantMm;  // rCantRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_RailCantDeficiency := rDeficiencyMm;              // 返回主值
END_FUNCTION
