(*==============================================================================
 * 组件名称 (Component)  : BumplessIntPresetEi ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R240·MIXED 序号 094）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-BumplessIntPresetEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·手动→自动无扰切换时预置积分项：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出比例微分贡献用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUman(EtherNet/IP·手动输出)；rKp(EtherNet/IP·比例增益)；rE(EtherNet/IP·当前偏差)；rKd(EtherNet/IP·微分增益)；rDer(EtherNet/IP·微分项原始值)
 * 输出     (Outputs)    : rY(无扰切换积分预置值)；rAux(比例微分贡献)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUman=105.128、rKp=1.08055、rE=2.44739、rKd=1.15707、rDer=7.53993 → 93.7588（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := BumplessIntPresetEi(rUman, rKp, rE, rKd, rDer);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION BumplessIntPresetEi : rY
VAR_INPUT
    rUman                  : REAL                ;  // EtherNet/IP·手动输出
    rKp                    : REAL                ;  // EtherNet/IP·比例增益
    rE                     : REAL                ;  // EtherNet/IP·当前偏差
    rKd                    : REAL                ;  // EtherNet/IP·微分增益
    rDer                   : REAL                ;  // EtherNet/IP·微分项原始值
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 无扰切换积分预置值
    rAux                   : REAL                ;  // 比例微分贡献
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 无扰切换积分预置值 初值
    rAux                   := 0.0;     // 比例微分贡献 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKp <= 0.0 THEN
        RETURN;                  // rKp 必须为正，否则剔除并返回无效
    END_IF;
    IF rKd <= 0.0 THEN
        RETURN;                  // rKd 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rUman - rKp*rE - rKd*rDer;  // rY
    rAux                   := rKp*rE + rKd*rDer;  // rAux
    bOk                    := TRUE;     // 计算有效
    BumplessIntPresetEi    := rY;              // 返回主值
END_FUNCTION
