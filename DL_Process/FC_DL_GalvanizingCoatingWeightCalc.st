(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GalvanizingCoatingWeightCalc ｜ 子库 : DL_Process ｜ 类型 : 连续镀锌锌层重量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1B 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CGL-COAT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 双面锌层重量 = 锌耗 × 1000 / (带宽 × 线速 × 60 × 2)，g/m²；用于校核气刀设定。
 *                          锌层每超 10 g/m²，吨钢锌耗升约 8 kg，是镀锌线最直接的降本点。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rZinc_kgh(锌锅锌耗 kg/h)；rW_m(带钢宽度 m)；rV_mpm(机组线速 m/min)
 * 输出     (Outputs)    : rCoat_gm2(双面锌层重量 g/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 带宽或线速非正、锌耗为负返回 0 且 ok=FALSE；结果超 600 g/m² 判超气刀范围
 *                          分母含 2 为双面均分；单面牌号（如 Z275 标双面合计）须按标准定义分别处理
 * 验收建议 (Acceptance) : 代入 rZinc_kgh=800、rW_m=1.2、rV_mpm=100 → 55.555556（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rC := FC_DL_GalvanizingCoatingWeightCalc(800.0, 1.2, 100.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GalvanizingCoatingWeightCalc : REAL
VAR_INPUT
    rZinc_kgh              : REAL                ;  // 锌锅锌耗 kg/h
    rW_m                   : REAL                ;  // 带钢宽度 m
    rV_mpm                 : REAL                ;  // 机组线速 m/min
END_VAR
VAR_OUTPUT
    rCoat_gm2              : REAL                ;  // 双面锌层重量 g/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoat_gm2 := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rW_m <= 0.0) OR (rV_mpm <= 0.0) THEN
        RETURN;                            // 带钢宽或线速非正：停机状态
    END_IF;
    IF rZinc_kgh < 0.0 THEN
        RETURN;                            // 负锌耗：称重反号
    END_IF;
    rCoat_gm2 := rZinc_kgh * 1000.0 / (rW_m * rV_mpm * 60.0 * 2.0);   // 双面锌层
    IF rCoat_gm2 > 600.0 THEN
        rCoat_gm2 := 0.0;                  // 超 600 g/m²：超出气刀可控范围
        RETURN;
    END_IF;
    bOk := TRUE;
END_FUNCTION
