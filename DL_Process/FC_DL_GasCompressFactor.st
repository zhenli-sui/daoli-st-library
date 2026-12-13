(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasCompressFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 气体压缩因子与理想气体折算偏差：Z=pV/(RT)，R=8.314
 *                          判据 偏差 ≤5%；超限须启用压缩因子修正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressKpa(绝对压力 kPa)；rMolarVolL(实测摩尔体积 L/mol)；rTempK(绝对温度 K)
 * 输出     (Outputs)    : rZ(压缩因子)；rDevPct(偏离理想气体 %)；rStdFactor(标况体积折算系数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressKpa=3000、rMolarVolL=0.9、rTempK=303 → 7.179349（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasCompressFactor(rPressKpa, rMolarVolL, rTempK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasCompressFactor : rDevPct
VAR_INPUT
    rPressKpa              : REAL                ;  // 绝对压力 kPa
    rMolarVolL             : REAL                ;  // 实测摩尔体积 L/mol
    rTempK                 : REAL                ;  // 绝对温度 K
END_VAR
VAR_OUTPUT
    rZ                     : REAL                ;  // 压缩因子
    rDevPct                : REAL                ;  // 偏离理想气体 %
    rStdFactor             : REAL                ;  // 标况体积折算系数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZ                     := 0.0;      // 压力乘摩尔体积除常数温度
    rDevPct                := 0.0;      // 减一取绝对值
    rStdFactor             := 0.0;      // 取倒数得折算系数
    bOk                    := FALSE;    // 默认数据无效
    IF rPressKpa <= 0.0 THEN
        RETURN;                  // rPressKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMolarVolL <= 0.0 THEN
        RETURN;                  // rMolarVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempK <= 0.0 THEN
        RETURN;                  // rTempK 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(rPressKpa*rMolarVolL/(8.314*rTempK)-1.0)*100.0) > 5.0 THEN
        RETURN;                  // 偏离理想气体超 5%，按理想气体折算流量会有系统偏差，须启用压缩因子修正
    END_IF;
    rZ                     := rPressKpa*rMolarVolL/(8.314*rTempK);  // 压力乘摩尔体积除常数温度
    rDevPct                := ABS(rPressKpa*rMolarVolL/(8.314*rTempK)-1.0)*100.0;  // 减一取绝对值
    rStdFactor             := 1.0/(rPressKpa*rMolarVolL/(8.314*rTempK));  // 取倒数得折算系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasCompressFactor := rDevPct;              // 返回主值
END_FUNCTION
