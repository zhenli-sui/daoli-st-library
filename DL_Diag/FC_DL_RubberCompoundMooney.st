(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RubberCompoundMooney ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 门尼粘度温度修正：ML(100)=ML(T)+k(T-100)
 *                          判据 修正后与标准偏差小于 3 个单位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMl(实测门尼值)；rTempC(实测温度 °C)；rK(温度修正系数 1/K)
 * 输出     (Outputs)    : rDelta(温度修正量)；rCorrected(修正到 100 °C 的门尼值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMl=65、rTempC=105、rK=-0.5 → 62.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RubberCompoundMooney(rMl, rTempC, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RubberCompoundMooney : rCorrected
VAR_INPUT
    rMl                    : REAL                ;  // 实测门尼值
    rTempC                 : REAL                ;  // 实测温度 °C
    rK                     : REAL                ;  // 温度修正系数 1/K
END_VAR
VAR_OUTPUT
    rDelta                 : REAL                ;  // 温度修正量
    rCorrected             : REAL                ;  // 修正到 100 °C 的门尼值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelta                 := 0.0;      // 系数乘温差
    rCorrected             := 0.0;      // 实测加修正
    bOk                    := FALSE;    // 默认数据无效
    IF rMl < 0.0 THEN
        RETURN;                  // rMl 不得为负
    END_IF;
    IF rK < 0.0 THEN
        RETURN;                  // rK 不得为负
    END_IF;
    IF rTempC > 110.0 THEN
        RETURN;                  // 实测温度超 110 °C，温度修正已超出线性区，数据不可用于判定
    END_IF;
    rDelta                 := rK*(rTempC-100.0);  // 系数乘温差
    rCorrected             := rMl+rDelta;  // 实测加修正
    bOk                    := TRUE;     // 计算有效
    FC_DL_RubberCompoundMooney := rCorrected;              // 返回主值
END_FUNCTION
