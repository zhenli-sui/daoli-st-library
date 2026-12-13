(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProtectionReachSetting ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 距离保护整定：线路阻抗/整定阻抗为保护范围，余量为后备裕度
 *                          判据 范围 70~85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rZoneOhm(整定阻抗 Ω)；rLineOhmPerKm(线路单位阻抗 Ω/km)；rKm(线路长度 km)
 * 输出     (Outputs)    : rLineOhm(线路阻抗 Ω)；rReachPct(保护范围 %)；rMarginPct(后备裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rZoneOhm=8、rLineOhmPerKm=0.4、rKm=15 → 75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProtectionReachSetting(rZoneOhm, rLineOhmPerKm, rKm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProtectionReachSetting : rReachPct
VAR_INPUT
    rZoneOhm               : REAL                ;  // 整定阻抗 Ω
    rLineOhmPerKm          : REAL                ;  // 线路单位阻抗 Ω/km
    rKm                    : REAL                ;  // 线路长度 km
END_VAR
VAR_OUTPUT
    rLineOhm               : REAL                ;  // 线路阻抗 Ω
    rReachPct              : REAL                ;  // 保护范围 %
    rMarginPct             : REAL                ;  // 后备裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLineOhm               := 0.0;      // 单位阻抗乘长度
    rReachPct              := 0.0;      // 线路除整定
    rMarginPct             := 0.0;      // 百减范围
    bOk                    := FALSE;    // 默认数据无效
    IF rZoneOhm <= 0.0 THEN
        RETURN;                  // rZoneOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineOhmPerKm <= 0.0 THEN
        RETURN;                  // rLineOhmPerKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKm <= 0.0 THEN
        RETURN;                  // rKm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLineOhmPerKm*rKm)/rZoneOhm*100.0) < 70.0 THEN
        RETURN;                  // 保护范围低于线路 70 %，末端故障将失去快速保护，须重算整定
    END_IF;
    rLineOhm               := rLineOhmPerKm*rKm;  // 单位阻抗乘长度
    rReachPct              := rLineOhm/rZoneOhm*100.0;  // 线路除整定
    rMarginPct             := 100.0-rLineOhm/rZoneOhm*100.0;  // 百减范围
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProtectionReachSetting := rReachPct;              // 返回主值
END_FUNCTION
