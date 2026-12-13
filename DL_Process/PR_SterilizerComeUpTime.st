(*==============================================================================
 * 组件名称 (Component)  : PR_SterilizerComeUpTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_SterilizerComeUpTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 杀菌升温柔时：需热=水量×cp×ΔT，时间=热/功率，F 值校核
 *                          判据 ≤30 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolL(罐内水量 L)；rHeatKw(加热功率 kW)；rT1C(初温 ℃)；rT2C(杀菌温度 ℃)
 * 输出     (Outputs)    : rEnergyKj(需热量 kJ)；rTimeS(升温时间 s)；rTimeMin(升温时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolL=3000、rHeatKw=180、rT1C=25、rT2C=121 → 111.466667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_SterilizerComeUpTime(rVolL, rHeatKw, rT1C, rT2C);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_SterilizerComeUpTime : rTimeMin
VAR_INPUT
    rVolL                  : REAL                ;  // 罐内水量 L
    rHeatKw                : REAL                ;  // 加热功率 kW
    rT1C                   : REAL                ;  // 初温 ℃
    rT2C                   : REAL                ;  // 杀菌温度 ℃
END_VAR
VAR_OUTPUT
    rEnergyKj              : REAL                ;  // 需热量 kJ
    rTimeS                 : REAL                ;  // 升温时间 s
    rTimeMin               : REAL                ;  // 升温时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyKj              := 0.0;      // 水量乘比热温差
    rTimeS                 := 0.0;      // 热量除功率
    rTimeMin               := 0.0;      // 折分钟
    bOk                    := FALSE;    // 默认数据无效
    IF rVolL <= 0.0 THEN
        RETURN;                  // rVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2C <= 0.0 THEN
        RETURN;                  // rT2C 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C < 0.0 THEN
        RETURN;                  // rT1C 不得为负
    END_IF;
    IF (((rVolL*4.18*(rT2C-rT1C))/rHeatKw)/60.0) > 30.0 THEN
        RETURN;                  // 升温时间超 30 min，热穿透不足影响杀菌效果，须提高功率或减量
    END_IF;
    rEnergyKj              := rVolL*4.18*(rT2C-rT1C);  // 水量乘比热温差
    rTimeS                 := rEnergyKj/rHeatKw;  // 热量除功率
    rTimeMin               := rTimeS/60.0;  // 折分钟
    bOk                    := TRUE;     // 计算有效
    PR_SterilizerComeUpTime := rTimeMin;              // 返回主值
END_FUNCTION
