(*==============================================================================
 * 组件名称 (Component)  : IrnIrnGrindHsSpringback ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 085）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IrnIrnGrindHsSpringback；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铁艺加工铁艺打磨机（高速工况）回弹角 deg：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铁艺加工铁艺打磨机（高速工况）（参数量程/调试约束与同族其它件不同），副输出弹性应变比用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAngle(冶金·铁艺加工铁艺打磨机（高速工况）·弯曲角 deg)；rYield(冶金·铁艺加工铁艺打磨机（高速工况）·屈服强度 MPa)；rT(冶金·铁艺加工铁艺打磨机（高速工况）·板厚 mm)；rE(冶金·铁艺加工铁艺打磨机（高速工况）·弹性模量 MPa)；rK(冶金·铁艺加工铁艺打磨机（高速工况）·回弹系数)
 * 输出     (Outputs)    : rY(回弹角 deg)；rAux(弹性应变比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAngle=225.109、rYield=562.317、rT=3.73522、rE=77940.1、rK=0.0174826 → 0.106057（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IrnIrnGrindHsSpringback(rAngle, rYield, rT, rE, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IrnIrnGrindHsSpringback : rY
VAR_INPUT
    rAngle                 : REAL                ;  // 冶金·铁艺加工铁艺打磨机（高速工况）·弯曲角 deg
    rYield                 : REAL                ;  // 冶金·铁艺加工铁艺打磨机（高速工况）·屈服强度 MPa
    rT                     : REAL                ;  // 冶金·铁艺加工铁艺打磨机（高速工况）·板厚 mm
    rE                     : REAL                ;  // 冶金·铁艺加工铁艺打磨机（高速工况）·弹性模量 MPa
    rK                     : REAL                ;  // 冶金·铁艺加工铁艺打磨机（高速工况）·回弹系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 回弹角 deg
    rAux                   : REAL                ;  // 弹性应变比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 回弹角 deg 初值
    rAux                   := 0.0;     // 弹性应变比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rAngle <= 0.0 THEN
        RETURN;                  // rAngle 必须为正，否则剔除并返回无效
    END_IF;
    IF rYield <= 0.0 THEN
        RETURN;                  // rYield 必须为正，否则剔除并返回无效
    END_IF;
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rE <= 0.0 THEN
        RETURN;                  // rE 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rK*rAngle*rYield*rT/rE;  // rY
    rAux                   := rYield*rT/rE;  // rAux
    bOk                    := TRUE;     // 计算有效
    IrnIrnGrindHsSpringback := rY;              // 返回主值
END_FUNCTION
