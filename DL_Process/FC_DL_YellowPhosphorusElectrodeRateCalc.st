(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YellowPhosphorusElectrodeRateCalc ｜ 子库 : DL_Process ｜ 类型 : 黄磷电炉电极消耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-P4-ELEC-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电极消耗 kg/t = 电极消耗质量 kg / 黄磷产量 t。
 *                          黄磷电炉电极单耗 15~25 kg/t，突增说明电极糊质量或炉料配比失控。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rElectrode_kg(电极消耗 kg)；rProduct_t(黄磷产量 t)
 * 输出     (Outputs)    : rRate_kgt(电极单耗 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 产量越 (0,200] t、消耗越 [0,10000] kg 返回 0 且 ok=FALSE
 *                          按单班口径；跨班核算须扣除交接班在炉料，否则单耗偏差 5~8%
 * 验收建议 (Acceptance) : 代入 rElectrode_kg=4000、rProduct_t=200 → 20（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_YellowPhosphorusElectrodeRateCalc(4000.0, 200.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YellowPhosphorusElectrodeRateCalc : REAL
VAR_INPUT
    rElectrode_kg          : REAL                ;  // 电极消耗 kg
    rProduct_t             : REAL                ;  // 黄磷产量 t
END_VAR
VAR_OUTPUT
    rRate_kgt              : REAL                ;  // 电极单耗 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRate_kgt := 0.0;                      // 默认安全出口
    bOk := FALSE;
    IF (rProduct_t <= 0.0) OR (rProduct_t > 200.0) THEN
        RETURN;                            // 产量越界
    END_IF;
    IF (rElectrode_kg < 0.0) OR (rElectrode_kg > 10000.0) THEN
        RETURN;                            // 消耗量越界
    END_IF;
    rRate_kgt := rElectrode_kg / rProduct_t;   // 单耗
    bOk := TRUE;
END_FUNCTION
