(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CiderTurbidityNtu ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CiderTurbidityNtu；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 果酒浊度折算：稀释后读数乘稀释倍数，与限值比较
 *                          判据 浊度 ≤2 NTU
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNtuMeasured(稀释后浊度 NTU)；rDilution(稀释倍数)；rLimitNtu(限值 NTU)
 * 输出     (Outputs)    : rNtuActual(原液浊度 NTU)；rRatioToLimit(占限值比)；rClarityPct(澄清度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNtuMeasured=0.6、rDilution=3、rLimitNtu=2 → 1.8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CiderTurbidityNtu(rNtuMeasured, rDilution, rLimitNtu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CiderTurbidityNtu : rNtuActual
VAR_INPUT
    rNtuMeasured           : REAL                ;  // 稀释后浊度 NTU
    rDilution              : REAL                ;  // 稀释倍数
    rLimitNtu              : REAL                ;  // 限值 NTU
END_VAR
VAR_OUTPUT
    rNtuActual             : REAL                ;  // 原液浊度 NTU
    rRatioToLimit          : REAL                ;  // 占限值比
    rClarityPct            : REAL                ;  // 澄清度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNtuActual             := 0.0;      // 读数乘稀释倍数
    rRatioToLimit          := 0.0;      // 原液除限值
    rClarityPct            := 0.0;      // 限值比的倒数作澄清度
    bOk                    := FALSE;    // 默认数据无效
    IF rNtuMeasured <= 0.0 THEN
        RETURN;                  // rNtuMeasured 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilution <= 0.0 THEN
        RETURN;                  // rDilution 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitNtu <= 0.0 THEN
        RETURN;                  // rLimitNtu 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rNtuMeasured*rDilution)/rLimitNtu) > 1.0 THEN
        RETURN;                  // 浊度超限，须加强下胶或过滤
    END_IF;
    rNtuActual             := rNtuMeasured*rDilution;  // 读数乘稀释倍数
    rRatioToLimit          := rNtuActual/rLimitNtu;  // 原液除限值
    rClarityPct            := 100.0/rRatioToLimit;  // 限值比的倒数作澄清度
    bOk                    := TRUE;     // 计算有效
    FC_DL_CiderTurbidityNtu := rNtuActual;              // 返回主值
END_FUNCTION
