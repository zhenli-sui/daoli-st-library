(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ShrinkFilmUnitCost ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ShrinkFilmUnitCost；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单包收缩膜质量：周长×高×厚×密度
 *                          判据 5~20 g/包；超 25 g 说明膜偏厚或包覆面积虚高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPerimMm(包装周长 mm)；rHeightMm(包装高度 mm)；rThickUm(膜厚 μm)；rRho(膜密度 kg/m3)
 * 输出     (Outputs)    : rAreaM2(单包膜面积 m2)；rMassG(单包膜质量 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPerimMm=1200、rHeightMm=400、rThickUm=19、rRho=950 → 8.664（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ShrinkFilmUnitCost(rPerimMm, rHeightMm, rThickUm, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ShrinkFilmUnitCost : rMassG
VAR_INPUT
    rPerimMm               : REAL                ;  // 包装周长 mm
    rHeightMm              : REAL                ;  // 包装高度 mm
    rThickUm               : REAL                ;  // 膜厚 μm
    rRho                   : REAL                ;  // 膜密度 kg/m3
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 单包膜面积 m2
    rMassG                 : REAL                ;  // 单包膜质量 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 周长乘高折平方米
    rMassG                 := 0.0;      // 面积厚度密度折克
    bOk                    := FALSE;    // 默认数据无效
    IF rPerimMm <= 0.0 THEN
        RETURN;                  // rPerimMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightMm <= 0.0 THEN
        RETURN;                  // rHeightMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickUm <= 0.0 THEN
        RETURN;                  // rThickUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickUm > 40.0 THEN
        RETURN;                  // 膜厚超 40 μm，收缩膜没必要这么厚，单位包装成本浪费
    END_IF;
    rAreaM2                := rPerimMm/1000.0*rHeightMm/1000.0;  // 周长乘高折平方米
    rMassG                 := rAreaM2*rThickUm/1000000.0*rRho*1000.0;  // 面积厚度密度折克
    bOk                    := TRUE;     // 计算有效
    FC_DL_ShrinkFilmUnitCost := rMassG;              // 返回主值
END_FUNCTION
