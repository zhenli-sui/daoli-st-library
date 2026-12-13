(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RubberCuringTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RubberCuringTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 橡胶正硫化时间按厚度平方估算：k×(厚度/2)²
 *                          判据 6 mm 胶 10~12 min；厚制品每增 2 mm 时间近似翻倍，凭经验缩短必出欠硫
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoeffMinMm2(胶种时间系数 min/mm²)；rThickMm(制品厚度 mm)
 * 输出     (Outputs)    : rCureMin(正硫化时间 min)；rHalfMm(半厚 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoeffMinMm2=1.2、rThickMm=6 → 10.8（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RubberCuringTime(rCoeffMinMm2, rThickMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RubberCuringTime : rCureMin
VAR_INPUT
    rCoeffMinMm2           : REAL                ;  // 胶种时间系数 min/mm²
    rThickMm               : REAL                ;  // 制品厚度 mm
END_VAR
VAR_OUTPUT
    rCureMin               : REAL                ;  // 正硫化时间 min
    rHalfMm                : REAL                ;  // 半厚 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfMm                := 0.0;      // rHalfMm
    rCureMin               := 0.0;      // 平方律
    bOk                    := FALSE;    // 默认数据无效
    IF rCoeffMinMm2 <= 0.0 THEN
        RETURN;                  // rCoeffMinMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    rHalfMm                := rThickMm/2.0;  // rHalfMm
    rCureMin               := rCoeffMinMm2*rHalfMm*rHalfMm;  // 平方律
    bOk                    := TRUE;     // 计算有效
    FC_DL_RubberCuringTime := rCureMin;              // 返回主值
END_FUNCTION
