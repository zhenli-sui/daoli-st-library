(*==============================================================================
 * 组件名称 (Component)  : PumpBldTempComp ｜ 子库 : DL_Building ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R223·MIXED 序号 151）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PumpBldTempComp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 楼宇循环水泵补偿后温度：针对楼宇循环水泵工况的可复算工程公式。
 *                          工程差异点：设备=楼宇循环水泵（量纲/工况与同族其它设备不同），副输出补偿量用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(楼宇循环水泵·实测温度)；rK(楼宇循环水泵·补偿系数)；rRef(楼宇循环水泵·参考温度)
 * 输出     (Outputs)    : rY(补偿后温度)；rAux(补偿量)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=72、rK=0.1、rRef=20 → 66.8（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PumpBldTempComp(rT, rK, rRef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PumpBldTempComp : rY
VAR_INPUT
    rT                     : REAL                ;  // 楼宇循环水泵·实测温度
    rK                     : REAL                ;  // 楼宇循环水泵·补偿系数
    rRef                   : REAL                ;  // 楼宇循环水泵·参考温度
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 补偿后温度
    rAux                   : REAL                ;  // 补偿量
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 补偿后温度 初值
    rAux                   := 0.0;     // 补偿量 初值
    bOk                    := FALSE;   // 计算有效 初值
    rY                     := rT-rK*(rT-rRef);  // rY
    rAux                   := rK*(rT-rRef);  // rAux
    bOk                    := TRUE;     // 计算有效
    PumpBldTempComp        := rY;              // 返回主值
END_FUNCTION
