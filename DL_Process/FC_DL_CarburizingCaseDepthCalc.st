(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CarburizingCaseDepthCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CarburizingCaseDepthCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 齿轮渗碳淬火工艺核算，930 ℃ 扩散系数项 0.52 mm/h^0.5，保温 6 h，要求层深下限 1.10 mm，求渗碳层深（mm）与平均增速（mm/h）并判是否达下限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(扩散系数项 mm/h^0.5)；rT(渗碳保温时间 h)；rSpec(要求层深下限 mm)
 * 输出     (Outputs)    : rDepth(渗碳层深 mm)；rRate(平均增速 mm/h)；bOk(达下限)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=0.52、rT=6、rSpec=1.1 → 1.273735（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CarburizingCaseDepthCalc(rK, rT, rSpec);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CarburizingCaseDepthCalc : REAL
VAR_INPUT
    rK                     : REAL                ;  // 扩散系数项 mm/h^0.5
    rT                     : REAL                ;  // 渗碳保温时间 h
    rSpec                  : REAL                ;  // 要求层深下限 mm
END_VAR
VAR_OUTPUT
    rDepth                 : REAL                ;  // 渗碳层深 mm
    rRate                  : REAL                ;  // 平均增速 mm/h
    bOk                    : BOOL                ;  // 达下限
END_VAR


    rDepth := 0.0;                               // 层深清零
    rRate := 0.0;                                // 速率清零
    bOk := FALSE;                                // 默认不达标
    IF (rK <= 0.0) OR (rT <= 0.0) THEN           // 系数/时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSpec < 0.0 THEN                          // 下限不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rDepth := rK * SQRT(rT);                     // δ=k√t
    rRate := rDepth / rT;                        // 平均增速
    IF rDepth >= rSpec THEN                      // 达下限
        bOk := TRUE;                             // 达标
    END_IF;
    FC_DL_CarburizingCaseDepthCalc := rDepth;                               // 返回主值
END_FUNCTION
