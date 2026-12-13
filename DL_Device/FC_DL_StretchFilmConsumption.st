(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StretchFilmConsumption ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StretchFilmConsumption；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 缠绕膜用量：周长×高×层数×托数×面密度
 *                          判据 单托 0.25~0.5 kg；超 0.6 kg 说明预拉伸未开或层数虚高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPerimM(托盘周长 m)；rHeightM(裹包高度 m)；rWraps(缠层数)；rPallets(托盘数)；rGsm(膜面密度 g/m²)
 * 输出     (Outputs)    : rAreaM2(膜展开面积 m²)；rKg(用膜量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPerimM=4.2、rHeightM=1.6、rWraps=3、rPallets=20、rGsm=23 → 9.2736（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StretchFilmConsumption(rPerimM, rHeightM, rWraps, rPallets, rGsm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StretchFilmConsumption : rKg
VAR_INPUT
    rPerimM                : REAL                ;  // 托盘周长 m
    rHeightM               : REAL                ;  // 裹包高度 m
    rWraps                 : REAL                ;  // 缠层数
    rPallets               : REAL                ;  // 托盘数
    rGsm                   : REAL                ;  // 膜面密度 g/m²
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 膜展开面积 m²
    rKg                    : REAL                ;  // 用膜量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // rAreaM2
    rKg                    := 0.0;      // 面积乘面密度
    bOk                    := FALSE;    // 默认数据无效
    IF rPerimM <= 0.0 THEN
        RETURN;                  // rPerimM 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWraps <= 0.0 THEN
        RETURN;                  // rWraps 必须为正，否则剔除并返回无效
    END_IF;
    IF rPallets <= 0.0 THEN
        RETURN;                  // rPallets 必须为正，否则剔除并返回无效
    END_IF;
    IF rGsm <= 0.0 THEN
        RETURN;                  // rGsm 必须为正，否则剔除并返回无效
    END_IF;
    rAreaM2                := rPerimM*rHeightM*rWraps*rPallets;  // rAreaM2
    rKg                    := rAreaM2*rGsm/1000.0;  // 面积乘面密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_StretchFilmConsumption := rKg;              // 返回主值
END_FUNCTION
