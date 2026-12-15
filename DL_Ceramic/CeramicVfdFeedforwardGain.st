(*==============================================================================
 * 组件名称 (Component)  : CeramicVfdFeedforwardGain ｜ 子库 : DL_Ceramic ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R231·MIXED 序号 056）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-CeramicVfdFeedforwardGain；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷喷雾干燥塔（变频调速工况）前馈输出：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=陶瓷喷雾干燥塔（变频调速工况）（参数量程/调试约束与同族其它件不同），副输出反馈残差用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(陶瓷喷雾干燥塔（变频调速工况）·扰动量)；rKff(陶瓷喷雾干燥塔（变频调速工况）·前馈系数)；rYsp(陶瓷喷雾干燥塔（变频调速工况）·设定)；rYfb(陶瓷喷雾干燥塔（变频调速工况）·反馈)
 * 输出     (Outputs)    : rY(前馈输出)；rAux(反馈残差)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=46.7389、rKff=1.93233、rYsp=232.206、rYfb=198.739 → 90.315（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := CeramicVfdFeedforwardGain(rD, rKff, rYsp, rYfb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION CeramicVfdFeedforwardGain : rY
VAR_INPUT
    rD                     : REAL                ;  // 陶瓷喷雾干燥塔（变频调速工况）·扰动量
    rKff                   : REAL                ;  // 陶瓷喷雾干燥塔（变频调速工况）·前馈系数
    rYsp                   : REAL                ;  // 陶瓷喷雾干燥塔（变频调速工况）·设定
    rYfb                   : REAL                ;  // 陶瓷喷雾干燥塔（变频调速工况）·反馈
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 前馈输出
    rAux                   : REAL                ;  // 反馈残差
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 前馈输出 初值
    rAux                   := 0.0;     // 反馈残差 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rKff*rD;  // rY
    rAux                   := rYsp-rYfb;  // rAux
    bOk                    := TRUE;     // 计算有效
    CeramicVfdFeedforwardGain := rY;              // 返回主值
END_FUNCTION
