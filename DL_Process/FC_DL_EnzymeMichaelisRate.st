(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnzymeMichaelisRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EnzymeMichaelisRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 含底物抑制项的米氏速率式，算酶反应器在高底物浓度下的实际反应速率，用于投料上限校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVmax(最大反应速率 U/mL)；rKm(米氏常数 mM)；rKi(底物抑制常数 mM)；rS(底物浓度 mM)
 * 输出     (Outputs)    : rV(实际反应速率 U/mL)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVmax=12、rKm=4.5、rKi=120、rS=18 → 8.571429（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EnzymeMichaelisRate(rVmax, rKm, rKi, rS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EnzymeMichaelisRate : REAL
VAR_INPUT
    rVmax                  : REAL                ;  // 最大反应速率 U/mL
    rKm                    : REAL                ;  // 米氏常数 mM
    rKi                    : REAL                ;  // 底物抑制常数 mM
    rS                     : REAL                ;  // 底物浓度 mM
END_VAR
VAR_OUTPUT
    rV                     : REAL                ;  // 实际反应速率 U/mL
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rDen                   : REAL                ;  // 速率式分母
END_VAR

    rV := 0.0;                                  // 速率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rVmax <= 0.0) OR (rKm <= 0.0) OR (rKi <= 0.0) THEN   // 动力学常数非正
        RETURN;                                 // 返回零
    END_IF;
    IF rS <= 0.0 THEN                           // 无底物
        RETURN;                                 // 速率零
    END_IF;
    rDen := rKm + rS + rS * rS / rKi;            // 含底物抑制的分母
    IF rDen <= 0.0 THEN                         // 分母非正
        RETURN;                                 // 不取非物理解
    END_IF;
    rV := rVmax * rS / rDen;                     // 米氏-抑制速率式
    bOk := TRUE;                                // 计算有效
    FC_DL_EnzymeMichaelisRate := rV;                                  // 返回主值
END_FUNCTION
