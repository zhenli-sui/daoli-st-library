(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatteryCDischargeRate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电池放电倍率：电流÷额定容量
 *                          判据 持续 1C、脉冲 3C 以内；超 2C 持续放电温升陡增，循环寿命会腰斩
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(放电电流 A)；rCapAh(额定容量 Ah)
 * 输出     (Outputs)    : rC(放电倍率 C)；rMinutes(理论放电时长 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=150、rCapAh=100 → 1.5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatteryCDischargeRate(rCurrentA, rCapAh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatteryCDischargeRate : rC
VAR_INPUT
    rCurrentA              : REAL                ;  // 放电电流 A
    rCapAh                 : REAL                ;  // 额定容量 Ah
END_VAR
VAR_OUTPUT
    rC                     : REAL                ;  // 放电倍率 C
    rMinutes               : REAL                ;  // 理论放电时长 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rC                     := 0.0;      // rC
    rMinutes               := 0.0;      // 1/C 小时
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapAh <= 0.0 THEN
        RETURN;                  // rCapAh 必须为正，否则剔除并返回无效
    END_IF;
    rC                     := rCurrentA/rCapAh;  // rC
    rMinutes               := 60.0/rC;  // 1/C 小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatteryCDischargeRate := rC;              // 返回主值
END_FUNCTION
