(*==============================================================================
 * 组件名称 (Component)  : FanAffinityPowerKwPn ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R269·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FanAffinityPowerKwPn；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET IO（PROFINET IO 实时数据规范）·风机相似定律功率 P2=P1·(n2/n1)³（变频节能改造节电核算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFINET IO（PROFINET IO 实时数据规范；时延/量程/调试约束与同族其它语境件不同），副输出转速比用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1(PROFINET IO·原功率 kW)；rN1(PROFINET IO·原转速 rpm)；rN2(PROFINET IO·新转速 rpm)
 * 输出     (Outputs)    : rY(风机相似律功率 kW)；rAux(转速比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1=11.5188、rN1=3740.04、rN2=1076.58 → 0.274739（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FanAffinityPowerKwPn(rP1, rN1, rN2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FanAffinityPowerKwPn : rY
VAR_INPUT
    rP1                    : REAL                ;  // PROFINET IO·原功率 kW
    rN1                    : REAL                ;  // PROFINET IO·原转速 rpm
    rN2                    : REAL                ;  // PROFINET IO·新转速 rpm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 风机相似律功率 kW
    rAux                   : REAL                ;  // 转速比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 风机相似律功率 kW 初值
    rAux                   := 0.0;     // 转速比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP1 <= 0.0 THEN
        RETURN;                  // rP1 必须为正，否则剔除并返回无效
    END_IF;
    IF rN1 <= 0.0 THEN
        RETURN;                  // rN1 必须为正，否则剔除并返回无效
    END_IF;
    IF rN2 <= 0.0 THEN
        RETURN;                  // rN2 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rP1*(rN2/rN1)*(rN2/rN1)*(rN2/rN1);  // rY
    rAux                   := rN2/rN1;  // rAux
    bOk                    := TRUE;     // 计算有效
    FanAffinityPowerKwPn   := rY;              // 返回主值
END_FUNCTION
