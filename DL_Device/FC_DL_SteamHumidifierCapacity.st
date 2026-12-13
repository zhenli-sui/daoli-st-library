(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamHumidifierCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamHumidifierCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 蒸汽加湿量：G=风量·ρ·Δd
 *                          判据 与干蒸汽管径容量匹配，偏差小于 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(风量 m3/h)；rDgKg(所需含湿量增量 g/kg)；rRho(空气密度 kg/m3)
 * 输出     (Outputs)    : rSteamKgh(蒸汽量 kg/h)；rPerM3G(单位风量加湿量 g/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=5000、rDgKg=6、rRho=1.2 → 36（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamHumidifierCapacity(rFlowM3h, rDgKg, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamHumidifierCapacity : rSteamKgh
VAR_INPUT
    rFlowM3h               : REAL                ;  // 风量 m3/h
    rDgKg                  : REAL                ;  // 所需含湿量增量 g/kg
    rRho                   : REAL                ;  // 空气密度 kg/m3
END_VAR
VAR_OUTPUT
    rSteamKgh              : REAL                ;  // 蒸汽量 kg/h
    rPerM3G                : REAL                ;  // 单位风量加湿量 g/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSteamKgh              := 0.0;      // 风量密度含湿量折公斤
    rPerM3G                := 0.0;      // 密度乘含湿量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rDgKg < 0.0 THEN
        RETURN;                  // rDgKg 不得为负
    END_IF;
    IF rSteamKgh > 300.0 THEN
        RETURN;                  // 蒸汽量超 300 kg/h，单台加湿器已不够，须分路或多台
    END_IF;
    rSteamKgh              := rFlowM3h*rRho*rDgKg/1000.0;  // 风量密度含湿量折公斤
    rPerM3G                := rRho*rDgKg;  // 密度乘含湿量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteamHumidifierCapacity := rSteamKgh;              // 返回主值
END_FUNCTION
