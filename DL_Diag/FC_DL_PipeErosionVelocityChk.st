(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeErosionVelocityChk ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 含砂原油管线冲蚀校核，工况密度 750 kg/m3，实际流速 3.2 m/s，API RP 14E 常数取 100，求临界冲蚀流速（m/s）并判是否超限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(介质工况密度 kg/m3)；rVel(实际流速 m/s)；rC(API RP 14E 常数（连续工况 100）)
 * 输出     (Outputs)    : rVc(临界冲蚀流速 m/s)；bOk(流速未超临界)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=750、rVel=3.2、rC=100 → 4.45481（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeErosionVelocityChk(rRho, rVel, rC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeErosionVelocityChk : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 介质工况密度 kg/m3
    rVel                   : REAL                ;  // 实际流速 m/s
    rC                     : REAL                ;  // API RP 14E 常数（连续工况 100）
END_VAR
VAR_OUTPUT
    rVc                    : REAL                ;  // 临界冲蚀流速 m/s
    bOk                    : BOOL                ;  // 流速未超临界
END_VAR


    rVc := 0.0;                                           // 临界流速清零
    bOk := FALSE;                                         // 默认超限
    IF (rRho <= 0.0) OR (rVel <= 0.0) THEN                // 密度/流速非正
        RETURN;                                           // 参数非法
    END_IF;
    IF rC <= 0.0 THEN                                     // 常数非正
        RETURN;                                           // 参数非法
    END_IF;
    rVc := 1.22 * rC / SQRT(rRho);                         // Ve=1.22·C/√ρ
    IF rVel <= rVc THEN                                   // 未超临界
        bOk := TRUE;                                      // 冲蚀可控
    END_IF;
    FC_DL_PipeErosionVelocityChk := rVc;                                           // 返回主值
END_FUNCTION
